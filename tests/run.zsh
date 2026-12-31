#!/usr/bin/env -S zsh -f
set -u
root=${0:A:h:h}
die() { print -r -u2 -- "FAIL $*"; exit 1; }
for f in "$root"/*.zsh "$root"/examples/* "$root"/tests/*.zsh; do
  zsh -fn "$f" || die "syntax in ${f:t}"
done

source "$root/lyra.zsh" || die 'loading Lyra'
for fn in draw_frame run_setup run_report; do
  (( ${+functions[$fn]} )) || die "missing $fn"
done

visible $'\e[1mOrbit\e[0m'
[[ $REPLY = 5 ]] || die 'colours counted in width'
fit 'Neovim' 4
[[ $REPLY = Neov ]] || die 'text truncation'

add head Editor '' '' 0
add_task Core 'Editor' ok
add_task Link 'Launcher' blocked
add_task Search 'Find' missing
add task Preview 'Preview' optional 0
add head Languages '' '' 0
add_task Python 'Interpreter' missing
[[ $(chosen) = 2 ]] || die 'recommended selection'
toggle 1
[[ $(chosen) = 3 ]] && wants Preview && wants Python || die 'select a group'
toggle 1
[[ $(chosen) = 1 ]] && wants Python || die 'clear one group'
set_all 1
[[ $(chosen) = 3 ]] || die 'installed and blocked must stay unselected'
if wants Core || wants Link; then die 'selected a protected row'; fi

demo=$root/examples/checklist.zsh
plan=$("$demo" --all) || die 'preview exit status'
[[ $plan = *Search*Python* && $plan != *Rust* && $plan != *Neovim* ]] || die 'dry run'
info=$("$demo" --check)
[[ $? = 1 && $info = *'1 installed, 2 missing'* ]] || die 'status report'
[[ $info != *$'\e['* ]] || die 'colour escapes in redirected output'
"$demo" </dev/null >/dev/null 2>&1
[[ $? = 2 ]] || die 'menu without terminal'

report=$("$root/examples/doctor.sh") || die 'demo report'
[[ $report = *'1 passed'*'0 to fix'*'2 to know about'* ]] || die 'report totals'
failed=$(
  brief=true
  sections=(mock:Example)
  check_mock() { bad 'Missing tool' 'Install the missing tool'; }
  run_report Test
)
[[ $? = 1 && $failed = *'1 to fix'*'Install the missing tool'* ]] || die 'error status and fix'
# Only named callbacks may run. Ordinary key input remains data.
add_task Missing && die 'incomplete task'
run_screen && die 'missing draw callback'
bind x leave || die 'named binding'
bind x 'leave now' 2>/dev/null && die 'inline binding'
bind x undefined_handler && die 'missing binding'
bind x && die 'incomplete binding'
[[ $bindings[x] == leave ]] || die 'failed binding changed an action'
bindings=()
lyra_text $'label\twith\nlines\rnew\u202eorder'
[[ $REPLY == 'label with lines new order' ]] || die 'plain field rendering'
fit '試' 4
visible "$REPLY"
(( REPLY == 4 )) || die 'wide text'
open_screen </dev/null >/dev/null && die 'accepted a non-terminal'
[[ $on_screen == false ]] || die 'unavailable terminal left active'

add task Installed 'Editor' ok 1 || die 'protected default'
add task Occupied 'Link' blocked 1 || die 'blocked default'
add task Invalid 'Invalid' unknown 1 && die 'unknown state'
add task Invalid 'Invalid' optional 2 && die 'bad selection'
add task Optional 'Previously chosen' optional 1 || die 'optional default'
wants Optional && [[ $(chosen) == 4 ]] || die 'eligible defaults'
if wants Installed || wants Occupied; then die 'protected defaults'; fi
toggle 0 && die 'zero index'
toggle 999 && die 'unknown row'
set_all 2 && die 'invalid group flag'
(
  integer applied=0
  install_chosen() { (( ++applied )); }
  unset dry
  mode=all
  run_setup >/dev/null || die 'dry by default'
  (( applied == 0 )) || die 'missing dry flag applied a plan'
  dry=unknown
  run_setup >/dev/null 2>&1
  [[ $? == 2 ]] || die 'invalid dry setting'
  dry=false mode=unknown
  run_setup >/dev/null 2>&1
  [[ $? == 2 && $applied == 0 ]] || die 'unknown mode'
  mode=all
  run_setup >/dev/null && (( applied == 1 )) || die 'explicit unattended action'
  run_task Occupied Skip unavailable || die 'skipped task'
  demo_failure() { return 1; }
  install_chosen() { run_task Optional Demo demo_failure; return 0; }
  run_setup >/dev/null 2>&1
  [[ $? == 1 ]] || die 'recorded task failure'
  install_chosen() { return 7; }
  run_setup >/dev/null
  [[ $? == 7 ]] || die 'installer exit status'
  unfunction install_chosen
  run_setup >/dev/null 2>&1
  [[ $? == 2 ]] || die 'missing installer'
) || die 'installer contract'

(
  sections=()
  run_report Test >/dev/null 2>&1
  [[ $? == 2 ]] || die 'empty report'
  check_one() { good 'First'; }
  for entry in 'unnamed' '1:One' 'no_check:Absent'; do
    sections=("$entry")
    run_report Test >/dev/null 2>&1
    [[ $? == 2 ]] || die 'invalid section'
  done
  sections=(one:One one:Two)
  run_report Test >/dev/null 2>&1
  [[ $? == 2 ]] || die 'duplicate section'
  sections=(one:One)
  for state_name in empty failed malformed; do
    check_one() {
      case $state_name in
        empty) return 0 ;;
        failed) good 'Started'; return 1 ;;
        malformed) print -r -- 'missing result fields' ;;
      esac
    }
    output=$(run_report Test)
    [[ $? == 1 && $output == *'1 to fix'* && $output != *'Everything works'* ]] ||
      die "incomplete check $state_name"
  done
  check_one() { note $'First\nsecond|more' $'Next\tstep'; }
  check_two() { good 'Ready'; }
  sections=(one:One two:Two)
  output=$(run_report Test) || die 'valid report'
  [[ $output == *'1 passed'*'1 to know about'*'First second│more'*'Next step'*'Ready'* ]] ||
    die 'result formatting and order'
  brief=true
  output=$(run_report Test) || die 'brief report'
  [[ $output != *Ready* ]] || die 'brief report showed a passing check'
  work=unchanged
  unsetopt extendedglob
  run_report Test >/dev/null && run_report Test >/dev/null || die 'repeat a report'
  [[ $work == unchanged && ! -o extendedglob ]] || die 'report leaked state'
  limit 0 /usr/bin/true && die 'zero timeout'
  limit 1 && die 'missing command'
  [[ $(limit 5 /usr/bin/printf '%s' 'two words') == 'two words' ]] || die 'command arguments'
) || die 'report contract'
(
  width=22
  frame=()
  columns_row '界面 width' $'Summary\nhere' 9 1 || die 'column composition'
  visible "$frame[1]"
  [[ $REPLY == 26 && $frame[1] != *$'\n'* ]] || die 'bounded cells'
  columns_row x y 22 && die 'no room for right cell'
  columns_row x y 0 && die 'missing left column'
  columns_row x y 5 2 && die 'unknown selection state'
  [[ ${#frame} == 1 ]] || die 'invalid cells changed the frame'
  # A smaller frame erases only its former rows, even on a reduced terminal.
  _inline_rows=6 rows=3
  out=$(_lyra_inline_frame first second)
  [[ $out == $'\r\e[2A'* && $out == *$'\e[1A\r' ]] || die 'inline row bounds'
) || die 'drawing modes'
print -r -- 'Lyra checks passed'
