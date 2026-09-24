#!/usr/bin/env bash

command_after_cd() {
  printf '%s' "$1" \
    | sed -E 's/^[[:space:]]*//; s/^(cd[[:space:]]+[^&;|]+([&;]{1,2}|\|\|)[[:space:]]*)+//'
}

first_word() { printf '%s' "$1" | awk '{print $1; exit}'; }

setting_words() {
  local -a words
  read -r -a words <<< "$(setting_value "$1")"
  [ "${#words[@]}" -gt 0 ] || return 0
  printf '%s\n' "${words[@]}"
}

setting_lists() {
  local wanted="$1" key="$2" word
  while IFS= read -r word; do
    [ "$word" = "$wanted" ] && return 0
  done < <(setting_words "$key")
  return 1
}

patched_paths() {
  printf '%s\n' "$1" | sed -n -E \
    -e 's/^\*\*\* (Add|Update|Delete) File:[[:space:]]*//p' \
    -e 's/^\*\*\* Move to:[[:space:]]*//p' \
    -e 's/^\+\+\+ b\///p'
}
