#!/usr/bin/env bash

secret_file_verdict() {
  local operation="$1" path="$2" cwd="${3:-.}" label="${4:-$1}" name
  [ -n "$path" ] || return 0
  name="${path##*/}"

  case "$name" in
    .env|.env.*)
      if ! setting_lists "$name" ENV_FILE_EXEMPTIONS; then
        printf 'deny Refusing %s on %s: an env file is treated as a secret, read or written. The names that may be read are %s.\n' \
          "$label" "$name" "$(setting_value ENV_FILE_EXEMPTIONS)"
        return 0
      fi
      ;;
  esac

  [ "$operation" = "write" ] || return 0
  setting_on GITIGNORE_GATE || return 0
  if git -C "$cwd" check-ignore --quiet -- "$path" 2>/dev/null; then
    printf "ask %s is gitignored, so this edit would not show in git status and would be hard to see or revert. Approve to go ahead.\n" "$path"
  fi
}
