#!/usr/bin/env bash

names_a_secret() {
  local named word
  named="$(printf '%s' "$1" | tr '[:lower:]' '[:upper:]')"
  while IFS= read -r word; do
    word="$(printf '%s' "$word" | tr '[:lower:]' '[:upper:]')"
    case "$named" in *"$word"*) return 0 ;; esac
  done < <(setting_words SENSITIVE_NAMES)
  return 1
}

env_dump_verdict() {
  local stripped="$1" first="$2" rest argument
  rest="$(printf '%s' "$stripped" | sed -E "s/^$first[[:space:]]*//")"
  case "$first" in
    printenv)
      argument="$(printf '%s' "$rest" | sed -E 's/^-[[:alpha:]0]+[[:space:]]*//' | awk '{print $1; exit}')"
      case "$argument" in
        [A-Za-z_]*)
          if names_a_secret "$argument"; then
            printf 'deny Refusing `printenv %s`: the name says it holds a secret.\n' "$argument"
          fi
          ;;
        *) printf 'deny Refusing `printenv`: it prints every environment variable, secrets included. Name the one you need, as in `printenv HOME`.\n' ;;
      esac
      ;;
    env)
      case "$(printf '%s' "$rest" | sed -E 's/^-[[:alpha:]0]+[[:space:]]*//')" in
        ""|"|"*|">"*|"&"*|";"*) printf 'deny Refusing `env`: it prints every environment variable, secrets included.\n' ;;
      esac
      ;;
    set)
      [ -n "$rest" ] || printf 'deny Refusing `set`: it prints every shell variable, secrets included.\n'
      ;;
    export)
      case "$rest" in
        ""|"-p"|"-p "*) printf 'deny Refusing `export -p`: it prints every exported variable, secrets included.\n' ;;
      esac
      ;;
    declare)
      case "$rest" in
        "-x"|"-x "*|"-px"|"-px "*|"-xp"|"-xp "*) printf 'deny Refusing `declare -x`: it prints every exported variable, secrets included.\n' ;;
      esac
      ;;
  esac
}

env_leak_verdict() {
  local command="$1" stripped first residue name
  stripped="$(command_after_cd "$command")"
  first="$(first_word "$stripped")"

  case "$first" in
    printenv|env|set|export|declare) env_dump_verdict "$stripped" "$first"; return 0 ;;
    echo|printf) ;;
    *) return 0 ;;
  esac

  residue="$(printf '%s' "$command" | sed -E "s/'[^']*'//g")"
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    if names_a_secret "$name"; then
      printf 'deny Refusing `%s`: it prints $%s, and the name says it holds a secret.\n' "$first" "$name"
      return 0
    fi
  done < <(printf '%s' "$residue" \
    | grep -oE '\$\{?[A-Za-z_][A-Za-z_0-9]*\}?' \
    | sed -E 's/^\$\{?//; s/\}$//' \
    | sort -u)
}
