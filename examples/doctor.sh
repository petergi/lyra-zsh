#!/usr/bin/env -S zsh -f
# A sample report. No inspections of the host or network are performed.
set -u
here=${0:A:h}
source "$here/../lyra.zsh" || exit 1
case ${1:-} in
  --demo) delay=200 ;;
  '') delay=0 ;;
  *) print -ru2 -- 'Expected --demo or no arguments.'; exit 2 ;;
esac
brief=false
sections=(editor:Editor languages:Languages)
check_editor() {
  good "Neovim"
  note "Project search is unavailable" "Choose Search in the sample checklist."
}
check_languages() {
  if (( delay )); then zselect -t "$delay" || :; fi
  note "Python is unavailable" "Choose Python in the sample checklist."
}
run_report "Developer tools"
