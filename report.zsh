# Lyra health reports. Load after ui.zsh. The calling script
#
#   - sets brief (true or false), and sections, as "name:Heading" entries
#   - defines a check_<name> function for each section, which calls good, note and bad
#   - calls run_report <title>, which returns 1 if anything is bad

# Each check prints one line: <result>|<what>|<how to fix it>
good() { print -r -- "ok|$1|"; }
note() { print -r -- "note|$1|${2:-}"; } # worth knowing, not a problem
bad() { print -r -- "bad|$1|${2:-}"; }
has() { command -v "$1" >/dev/null 2>&1; }

# Runs a command with a time limit, and away from the terminal so that it cannot
# ask for anything.
limit() { # limit <seconds> <command...>
  perl -MPOSIX -e 'setsid(); alarm shift; exec @ARGV or exit 127' "$@" </dev/null
}

run_report() {
  local s file finished nok nbad nnote line result what fix
  work=$(mktemp -d) || exit 1
  clean_up() {
    [ -t 1 ] && print -n '\r\e[K\e[?25h'
    rm -rf "${work:?}"
  }
  trap clean_up EXIT
  trap 'exit 130' INT TERM HUP

  for s in "${sections[@]}"; do
    { "check_${s%%:*}" >"$work/${s%%:*}"; : >"$work/${s%%:*}.done"; } 2>/dev/null &
  done
  if [ -t 1 ]; then
    spinner=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏) turn=0
    print -n '\e[?25l'
    while finished=("$work"/*.done(N)) && ((${#finished} < ${#sections} && ${#jobstates} > 0)); do
      turn=$((turn % 10 + 1))
      bar ${#finished} ${#sections} 24
      print -rn -- $'\r'"  $cyan${spinner[turn]}$off Checking  $REPLY  ${#finished} of ${#sections}"$'\e[K'
      zselect -t 8
    done
    print -n '\r\e[K\e[?25h'
  fi
  wait

  count() { cat "$work"/*~*.done | grep -c "^$1|"; }
  setopt extendedglob
  nok=$(count ok) nbad=$(count bad) nnote=$(count note)

  measure 72
  print
  if ((nbad > 0)); then line="$red✗$off ${bold}Some things need fixing$off"
  elif ((nnote > 0)); then line="$green✓$off ${bold}Everything works$off, with a few notes"
  else line="$green✓$off ${bold}Everything works$off"; fi
  box_top "$1" ""
  box_row
  box_row "  $line"
  box_row "  $green✓$off $nok passed   $red✗$off $nbad to fix   $yellow!$off $nnote to know about"
  box_row
  box_bottom
  print_frame
  print

  for s in "${sections[@]}"; do
    file=$work/${s%%:*}
    $brief && ! grep -qE '^(bad|note)\|' "$file" && continue
    [ -s "$file" ] || continue
    print -r -- "  $bold$cyan${s#*:}$off"
    while IFS='|' read -r result what fix; do
      case "$result" in
        ok) $brief || print -r -- "    $green✓$off $what" ;;
        note) print -r -- "    $yellow!$off $what" ;;
        bad) print -r -- "    $red✗ $what$off" ;;
      esac
      [ -n "$fix" ] && print -r -- "      $dim→ $fix$off"
    done <"$file"
    print
  done

  ((nbad == 0))
}
