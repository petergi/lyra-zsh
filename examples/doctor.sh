#!/usr/bin/env -S zsh -f
# A sample report. No inspections of the host or network are performed.
set -u
here=${0:A:h}
source "$here/../lyra.zsh" || exit 1
brief=false
sections=(editor:Editor languages:Languages)
check_editor() {
  good "Neovim"
  note "Project search is unavailable" "Choose Search in the sample checklist."
}
check_languages() {
  note "Python is unavailable" "Choose Python in the sample checklist."
}
run_report "Developer tools"
