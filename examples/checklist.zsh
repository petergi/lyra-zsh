#!/usr/bin/env -S zsh -f
# This example uses fictional status values and never installs anything.
set -u
here=${0:A:h}
source "$here/../lyra.zsh" || exit 1
title="Developer tools"
install_label="Preview recommended tools"
mode=menu display=full
dry=true
case ${1:-} in
  --inline) display=inline ;;
  --check) mode=check ;;
  --all)   mode=all ;;
  '') ;;
  *) print -u2 -- 'Expected --inline, --check, --all or no arguments.'; exit 2 ;;
esac

add head Editor '' '' 0
add_task Neovim 'Text editor' ok
add_task Search 'Project search' missing
add head Languages '' '' 0
add_task Python 'Interpreter and debugger' missing
add task Rust 'Compiler and formatter' optional 0
add task Go 'Compiler and debugger' optional 0
run_setup "$display"
