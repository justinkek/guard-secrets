#!/usr/bin/env bash

payload="$(cat)"

hooks="$(dirname "$0")"
. "$hooks/lib/say.sh"
. "$hooks/lib/command-line-lib.sh"
. "$hooks/lib/tool-call-lib.sh"
. "$hooks/lib/secret-file-policy-lib.sh"
. "$hooks/lib/secret-read-policy-lib.sh"
. "$hooks/lib/env-leak-policy-lib.sh"

tool="$(hook_field "$payload" tool_name)"
cwd="$(hook_field "$payload" cwd)"
cwd="${cwd:-$PWD}"

patch_verdicts() {
  local patch="$1" path
  while IFS= read -r path; do
    [ -n "$path" ] || continue
    case "$path" in /*) ;; *) path="$cwd/$path" ;; esac
    secret_file_verdict write "$path" "$cwd" "$tool"
  done < <(patched_paths "$patch")
}

verdicts() {
  local command
  case "$(printf '%s' "$tool" | tr '[:upper:]' '[:lower:]')" in
    read|grep)
      secret_file_verdict read "$(tool_path "$payload")" "$cwd" "$tool"
      ;;
    edit|write|multiedit|notebookedit)
      secret_file_verdict write "$(tool_path "$payload")" "$cwd" "$tool"
      ;;
    bash)
      command="$(tool_input_field "$payload" command)"
      [ -n "$command" ] || return 0
      secret_read_verdict "$command"
      env_leak_verdict "$command"
      patch_verdicts "$command"
      ;;
    apply_patch)
      command="$(tool_input_field "$payload" command)"
      [ -n "$command" ] || command="$(tool_input_field "$payload" input)"
      if [ -z "$(patched_paths "$command")" ]; then
        printf 'deny Refusing this patch: no file path could be read out of it, so it cannot be checked for an env file.\n'
        return 0
      fi
      patch_verdicts "$command"
      ;;
  esac
}

verdict_said "$(verdicts | strictest_verdict)"
exit 0
