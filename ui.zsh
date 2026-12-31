# Lyra terminal drawing, key events and screen management.
# Plain zsh, and nothing else is needed.
#
# A screen is a function that draws, plus keys that are bound to actions:
#
#   bind up 'at=$((at - 1))'  q leave
#   run_screen draw_menu
#
# The ideas (events with names, key bindings, one write per frame, and redraws that
# wait while a key is held) come from https://github.com/alganet/tuish.

zmodload zsh/langinfo zsh/zselect
# The lines and symbols need UTF-8, which every Mac terminal can show.
if [[ ${langinfo[CODESET]} != UTF-8 ]]; then
  unset LC_ALL
  LC_CTYPE=en_US.UTF-8
fi

bold=$'\e[1m' dim=$'\e[2m' reverse=$'\e[7m' off=$'\e[0m'
red=$'\e[31m' green=$'\e[32m' yellow=$'\e[33m' cyan=$'\e[36m'
[[ -t 1 && -z ${NO_COLOR:-} && ${TERM:-} != dumb ]] || bold='' dim='' reverse='' off='' red='' green='' yellow='' cyan=''

rows=24 cols=80 # the terminal
width=76        # inside a box
frame=()        # the lines of the screen being drawn

measure() { # sets rows, cols and width. Give it the widest a box may be
  local size
  size=$(stty size 2>/dev/null || stty size 2>/dev/null </dev/tty) && [[ $size == [1-9]*' '[1-9]* ]] &&
    rows=${size% *} cols=${size#* }
  width=$((cols - 6))
  ((width > $1)) && width=$1
  ((width < 20)) && width=20
}

fit() { # fit <text> <columns>: cuts or pads the text. Sets REPLY
  REPLY=${(mr:$2:)1}
}

visible() { # the columns that text takes up, without its colours. Sets REPLY
  setopt localoptions extendedglob
  local plain=${1//$'\e['[0-9;]#m/}
  REPLY=${(m)#plain}
}

# The parts of a box. Each adds one line to the frame.
box_top() { # box_top <title> <text on the right>
  local left="─ $bold$1$off$dim " right=""
  [[ -n ${2:-} ]] && right=" $off$2$dim ─"
  visible "$left$right"
  local n=$((width - REPLY))
  ((n < 0)) && n=0
  frame+=("  $dim╭$left${(l:$n::─:):-}$right╮$off")
}
box_line() { frame+=("  $dim├${(l:$width::─:):-}┤$off"); }
box_bottom() { frame+=("  $dim╰${(l:$width::─:):-}╯$off"); }
box_row() { # box_row [text] [right-hand edge]
  visible "${1:-}"
  local n=$((width - REPLY))
  ((n < 0)) && n=0
  frame+=("  $dim│$off${1:-}${(l:$n:):-}${2:-$dim│$off}")
}

bar() { # bar <part> <whole> <columns>: a progress bar. Sets REPLY
  local full=0
  (($2 > 0)) && full=$(($1 * $3 / $2))
  REPLY="$green${(l:$full::━:):-}$off$dim${(l:$(($3 - full))::━:):-}$off"
}

print_frame() { print -rl -- "${frame[@]}"; frame=(); }

# Full-screen menus
on_screen=false saved_tty=''
open_screen() {
  saved_tty=$(stty -g)
  on_screen=true
  stty -echo -icanon min 1 time 0 # send each key at once, not whole lines
  print -n '\e[?1049h\e[?25l\e[?7l' # own screen, no cursor, cut long lines
}
close_screen() {
  $on_screen || return 0
  on_screen=false
  print -n '\e[?7h\e[?25h\e[?1049l'
  stty "$saved_tty"
}
draw_frame() { # redraws in one go, without clearing first, so it never flickers
  local eol=$'\e[K\n'
  print -rn -- $'\e[?2026h\e[H'"${(pj:$eol:)frame[1,rows]}"$'\e[K\e[J\e[?2026l'
  frame=()
}

# Events. next_event sets event to a key name such as up, enter or space, to the
# character typed, to resize, or to closed when the terminal has gone away. Set tick
# to a number of seconds to also get a tick event that often while no key is pressed.
event='' resized=false tick=0
TRAPWINCH() { resized=true; }

next_event() {
  local a b='' since=$SECONDS polls=0 current
  while true; do
    if $resized; then
      resized=false event=resize
      return
    fi
    # A timed byte read can block until the next key on macOS. Poll the
    # terminal first so a window resize also wakes an idle screen.
    if zselect -t 15 -r 0; then
      read -rsk1 a && break
      event=closed
      return
    fi
    [[ -t 0 ]] || { event=closed; return; }
    # Some shells defer WINCH while blocked in zselect. Check the terminal
    # occasionally when idle, without starting subprocesses while scrolling.
    if (( ++polls >= 4 )); then
      polls=0
      if current=$(stty size 2>/dev/null || stty size 2>/dev/null </dev/tty) && [[ $current == [1-9]*" "[1-9]* && $current != "$rows $cols" ]]; then
        event=resize
        return
      fi
    fi
    if ((tick > 0 && SECONDS - since >= tick)); then
      event=tick
      return
    fi
  done
  case $a in
    $'\n' | $'\r') event=enter ;;
    ' ') event=space ;;
    $'\C-c') event=q ;;
    $'\e')
      event=esc
      zselect -t 5 -r 0 && read -rsk1 a || return 0
      while zselect -t 5 -r 0 && read -rsk1 a; do
        b+=$a
        [[ $a == [A-Za-z~] ]] && break
      done
      case $b in
        A) event=up ;;
        B) event=down ;;
        H | '1~') event=home ;;
        F | '4~') event=end ;;
        '5~') event=pgup ;;
        '6~') event=pgdn ;;
        *) event=unknown ;;
      esac
      ;;
    *) event=$a ;;
  esac
}

typeset -A bindings
leaving=false
bind() { bindings+=("$@"); } # bind <event> <action> [<event> <action>...]
leave() { leaving=true; }    # ends run_screen after the current action

run_screen() { # run_screen <function that draws>
  local waited=0
  leaving=false
  "$1"
  until $leaving; do
    next_event
    [[ $event == closed ]] && exit 1
    [[ -n ${bindings[$event]:-} ]] && eval "${bindings[$event]}"
    $leaving && break
    # While a key is held, catch up with it first, but still draw now and then.
    if ((waited < 8)) && zselect -t 0 -r 0; then
      waited=$((waited + 1))
      continue
    fi
    waited=0
    "$1"
  done
  bindings=()
}
