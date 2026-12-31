#!/usr/bin/env -S zsh -f
# Exercise Lyra only against in-memory sample data. No installer or network.
emulate -L zsh
setopt nounset extendedglob
root=${0:A:h:h}
source "$root/lyra.zsh" || exit 1
die() { print -ru2 -- "Lyra invariant failed at step ${step:-0}: $*"; exit 1; }

# A narrow source policy complements syntax checks and runtime tests.
for module in "$root"/*.zsh; do
  zsh -fn "$module" || die "syntax: ${module:t}"
  while IFS= read -r line; do
    [[ $line == [[:space:]]#\#* ]] && continue
    if [[ $line =~ '(^|[;|&()[:space:]])(eval|bash|shopt|mapfile|readarray)([;|&()[:space:]]|$)' ]]; then
      die "review dynamic evaluation or non-Zsh syntax in ${module:t}"
    fi
  done < "$module"
done

# Replay a reproducible mix of labels, separators and widths.
RANDOM=3517
typeset -a alphabet=('a' 'B' ' ' 'é' '界' 'λ' '.' '%' '|' ':' $'\n' $'\r' $'\t' $'\u2028')
integer step j length columns
for ((step=1; step<=300; ++step)); do
  label=''
  length=$(( RANDOM % 64 ))
  columns=$(( 1 + RANDOM % 80 ))
  for ((j=0; j<length; ++j)); do
    label+=$alphabet[1+RANDOM%${#alphabet}]
  done
  lyra_text "$label"
  [[ $REPLY != *[[:cntrl:]]* && $REPLY != *$'\u2028'* ]] || die 'multiline text'
  plain=$REPLY
  lyra_text "$plain"
  [[ $REPLY == "$plain" ]] || die 'text normalization changed on second pass'
  fit "$label" "$columns" || die 'fit'
  visible "$REPLY"
  (( REPLY == columns )) || die 'column budget'
  row=$(note "$label" "Test result")
  [[ $row != *$'\n'* && $row == note\|*\|Test\ result && ${#${row//[^\|]/}} == 2 ]] ||
    die 'report framing'
done

# Keep an independent selection model to compare with each checklist operation.
add head Sample '' '' 0 || die 'heading'
add_task Ready Installed ok || die 'present'
add_task Busy Unavailable blocked || die 'blocked'
add_task Language Required missing || die 'missing'
add task Theme Optional optional 0 || die 'optional'
integer language=1 theme=0 action
for ((step=1; step<=1000; ++step)); do
  action=$(( RANDOM % 7 ))
  case $action in
    0) toggle 1; language=$(( !(language && theme) )); theme=$language ;;
    1|2) toggle $((action + 1)) ;;
    3) toggle 4; language=$((1 - language)) ;;
    4) toggle 5; theme=$((1 - theme)) ;;
    5|6) language=$((action - 5)); theme=$language; set_all "$theme" ;;
  esac
  [[ $sel[1] == 0 && $sel[2] == 0 && $sel[3] == 0 ]] || die 'protected row'
  [[ $sel[4] == "$language" && $sel[5] == "$theme" ]] || die 'selection model'
done
print -r -- 'Lyra policy, 300 text cases and 1,000 selection steps passed.'
