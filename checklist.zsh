# Lyra checklist. Load after ui.zsh. The calling script
#
#   - sets mode (menu, all or check), dry (true or false), here, title and install_label
#   - adds rows with add and add_task
#   - defines install_chosen, which installs the rows that wants says are chosen
#   - calls run_setup

# One entry per row. sel: 1 when chosen. state:
#   ok, missing
#   optional  not installed, which is fine. Never chosen by default
#   blocked   something else is in its place
kind=() name=() text=() state=() sel=()
count=0

add() { # add <kind> <name> <description> <state> <chosen by default>
  kind+=("$1") name+=("$2") text+=("$3") state+=("$4") sel+=("$5")
  count=$((count + 1))
}

add_task() { # add_task <name> <description> <ok|missing|blocked>
  local chosen=0
  [ "$3" = missing ] && chosen=1
  add task "$1" "$2" "$3" "$chosen"
}

is() { if "$@" >/dev/null 2>&1; then echo ok; else echo missing; fi; }

chosen() { # how many rows are chosen
  local i n=0
  for ((i = 1; i <= count; i++)); do n=$((n + sel[i])); done
  echo "$n"
}

in_state() { # in_state <state>: how many rows are in it
  local i n=0
  for ((i = 1; i <= count; i++)); do
    [ "${kind[i]}" != head ] && [ "${state[i]}" = "$1" ] && n=$((n + 1))
  done
  echo "$n"
}

can_choose() { [[ ${state[$1]} == (missing|optional) ]]; }

wants() { # wants <task>
  local i
  for ((i = 1; i <= count; i++)); do
    [ "${kind[i]}" = task ] && [ "${name[i]}" = "$1" ] && [ "${sel[i]}" = 1 ] && return 0
  done
  return 1
}

draw_main_menu() {
  local i line=""
  measure 64
  frame=("")
  $dry && line="${yellow}dry run: nothing will change$off"
  box_top "$title" "$line"
  box_row
  bar $ok $total $((width - 4))
  box_row "  $REPLY"
  line="  $green✓$off $ok installed"
  if ((missing > 0)); then line+="   $yellow●$off $missing missing"; else line+="   ${dim}nothing missing$off"; fi
  box_row "$line"
  box_row
  box_line
  box_row
  for i in {1..4}; do
    line=${labels[i]}
    if ((i == at)); then
      fit " ❯ $line" $((width - 2))
      box_row " $cyan$reverse$bold$REPLY$off"
    else
      box_row "    $line"
    fi
  done
  box_row
  box_bottom
  frame+=("" "    ${dim}↑↓ move   enter choose   q quit$off")
  draw_frame
}

main_menu() { # sets choice to all, custom, doctor or quit
  local at=1 ok=$(in_state ok) missing=$(in_state missing) total
  local ids=(all custom doctor quit)
  local labels=("$install_label ($(chosen))" "Choose what to install" "Check that everything works" "Quit")
  total=$((ok + missing + $(in_state blocked)))
  choice=quit
  local up='at=$(((at + 2) % 4 + 1))' down='at=$((at % 4 + 1))' pick='choice=${ids[at]}; leave'
  bind up "$up" k "$up" down "$down" j "$down" enter "$pick" space "$pick" q leave esc leave
  run_screen draw_main_menu
}

toggle() { # toggle <row>: a heading toggles its whole group
  local i=$1 j on=0
  if [ "${kind[i]}" != head ]; then
    can_choose $i && sel[i]=$((1 - sel[i]))
    return
  fi
  for ((j = i + 1; j <= count; j++)); do
    [ "${kind[j]}" = head ] && break
    can_choose $j && [ "${sel[j]}" = 0 ] && on=1
  done
  for ((j = i + 1; j <= count; j++)); do
    [ "${kind[j]}" = head ] && break
    can_choose $j && sel[j]=$on
  done
}

set_all() { # set_all <0|1>
  local i
  for ((i = 1; i <= count; i++)); do
    [ "${kind[i]}" != head ] && can_choose $i && sel[i]=$1
  done
}

draw_list() {
  local i line mark colour edge label about size thumb=0
  measure 100
  room=$((rows - 6))
  ((room < 3)) && room=3
  ((room > count)) && room=$count
  ((top > count - room + 1)) && top=$((count - room + 1))
  ((at < top)) && top=$at
  ((at >= top + room)) && top=$((at - room + 1))
  # The thick part of the right-hand edge shows where you are in the list.
  size=$((room * room / count))
  ((size < 1)) && size=1
  ((count > room)) && thumb=$(((top - 1) * (room - size) / (count - room)))

  frame=("")
  box_top "Choose what to install" "$green$(chosen) chosen$off"
  for ((i = top; i < top + room; i++)); do
    colour="" about="" edge=""
    if [ "${kind[i]}" = head ]; then
      label=" ${name[i]}" about=${tally[$i]:-} colour=$bold$cyan
    else
      case "${state[i]}" in
        ok) mark="✓" colour=$dim ;;
        blocked) mark="!" colour=$yellow ;;
        *) if [ "${sel[i]}" = 1 ]; then mark="●" colour=$green; else mark="○"; fi ;;
      esac
      label="   $mark ${name[i]##*/}" about=${text[i]}
      [ "${state[i]}" = blocked ] && about+=" (something else is there)"
    fi
    fit "$label" 32
    label=$REPLY
    fit "$about" $((width > 34 ? width - 33 : 1))
    about=$REPLY
    if ((i == at)); then
      line="$cyan$reverse$label$about $off"
    else
      line="$colour$label$off$dim$about$off"
    fi
    ((count > room && i - top >= thumb && i - top < thumb + size)) && edge="$cyan┃$off"
    box_row "$line" "$edge"
  done
  box_bottom
  frame+=("    ${dim}✓ installed   ● will install   ○ skip$off")
  if ((cols >= 68)); then
    frame+=("    ${dim}↑↓ move   space tick   a all   n none   enter continue   q back$off")
  else
    frame+=("   ${dim}↑↓ move  Space toggle  Enter next  q back$off")
  fi
  draw_frame
}

move() { # move <rows>, stopping at the ends of the list
  at=$((at + $1))
  ((at < 1)) && at=1
  ((at > count)) && at=$count
}

pick() { # the checklist. Returns 1 to go back
  local at=1 top=1 room=1 go=false i group n all
  # How much of each group is installed, for its heading
  local -A tally
  for ((i = 1; i <= count; i++)); do
    if [ "${kind[i]}" = head ]; then
      group=$i n=0 all=0
    else
      all=$((all + 1))
      [ "${state[i]}" = ok ] && n=$((n + 1))
      tally[$group]="$n of $all"
    fi
  done
  bind up 'move -1' k 'move -1' down 'move 1' j 'move 1' \
    pgup 'move -$room' pgdn 'move $room' home 'at=1' end 'at=$count' \
    space 'toggle $at' a 'set_all 1' n 'set_all 0' \
    enter 'go=true; leave' q leave esc leave
  run_screen draw_list
  $go
}

show_plan() {
  local i n=0 list=""
  echo "${bold}To install${off}"
  for ((i = 1; i <= count; i++)); do
    [ "${sel[i]}" = 1 ] || continue
    if [ "${kind[i]}" = task ]; then
      printf '  %-18s %s\n' "${name[i]}" "${text[i]}"
    else
      list+="${name[i]##*/} " n=$((n + 1))
    fi
  done
  if [ $n -gt 0 ]; then
    printf '\n  Packages (%s):\n' $n
    fold -s -w 74 <<<"$list" | sed 's/^/    /'
  fi
}

show_state() {
  local i
  local -A mark
  mark=(ok "  $green✓$off" missing "  $yellow●$off" blocked "  $red✗$off" optional "  $dim○$off")
  for ((i = 1; i <= count; i++)); do
    if [ "${kind[i]}" = head ]; then
      printf '\n%s\n' "$bold$cyan${name[i]}$off"
    elif [ -t 1 ]; then
      printf '%s %-28s %s\n' "${mark[${state[i]}]}" "${name[i]##*/}" "$dim${text[i]}$off"
    else # doctor.sh reads these words
      printf '  %-8s %-28s %s\n' "${state[i]}" "${name[i]##*/}" "${text[i]}"
    fi
  done
  printf '\n%s installed, %s missing' "$(in_state ok)" "$(in_state missing)"
  [ "$(in_state blocked)" -gt 0 ] && printf ', %s blocked by something else' "$(in_state blocked)"
  echo
}

# ------------------------------------------------------------------------------
# Installing
# ------------------------------------------------------------------------------

failed=()
step() { printf '\n%s\n' "$cyan$bold❯ $*$off"; }
fail() { failed+=("$1"); echo "${yellow}Failed: $1${off}" >&2; }

run_task() { # run_task <task> <title> <function>
  wants "$1" || return
  step "$2"
  "$3" || fail "$2"
}

# ------------------------------------------------------------------------------

run_setup() { # the menu, the plan and the question, then install_chosen
  local i answer choice
  trap close_screen EXIT
  trap 'exit 130' INT TERM HUP
  case "$mode" in
    check)
      show_state
      [ "$(in_state missing)" -eq 0 ] && [ "$(in_state blocked)" -eq 0 ]
      exit
      ;;
    menu)
      if [ ! -t 0 ] || [ ! -t 1 ]; then
        echo "The menu needs a terminal. Use --all or --check instead." >&2
        exit 2
      fi
      open_screen
      while true; do
        choice=""
        main_menu
        case "$choice" in
          quit) exit 0 ;;
          all) break ;;
          custom) pick && break ;;
          doctor) close_screen; exec "$here/doctor.sh" ;;
        esac
      done
      close_screen
      ;;
  esac

  for ((i = 1; i <= count; i++)); do
    [ "${state[i]}" = blocked ] &&
      echo "${yellow}Skipping ${name[i]}: something else is already there. Move that away to install it.${off}"
  done

  if [ "$(chosen)" -eq 0 ]; then
    echo "Nothing to install."
    exit 0
  fi
  show_plan
  $dry && exit 0
  if [ "$mode" = menu ]; then
    printf '\nInstall these? [Y/n] '
    read -r answer
    case "$answer" in "" | y | Y | yes) ;; *) echo "Nothing changed."; exit 0 ;; esac
  fi
  install_chosen
}
