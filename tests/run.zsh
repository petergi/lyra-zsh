#!/usr/bin/env -S zsh -f
set -u
root=${0:A:h:h}
die() { print -r -u2 -- "FAIL $*"; exit 1; }
for f in "$root"/*.zsh "$root"/examples/* "$root"/tests/*.zsh; do
  zsh -n "$f" || die "syntax in ${f:t}"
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
print -r -- 'Lyra checks passed'
