#!/usr/bin/env bash

tool_input_field() {
  local payload="$1" key="$2"
  if command -v jq >/dev/null 2>&1 && printf '%s' "$payload" | jq --exit-status . >/dev/null 2>&1; then
    printf '%s' "$payload" | jq --raw-output --arg k "$key" \
      '(.tool_input // .toolInput // {}) | if type == "object" and has($k) and .[$k] != null then .[$k] | tostring else empty end'
    return 0
  fi
  printf '%s' "$payload" \
    | sed -n "s/.*\"$key\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p" | head -n 1
}

tool_path() {
  local payload="$1" key found
  for key in file_path path notebook_path; do
    found="$(tool_input_field "$payload" "$key")"
    if [ -n "$found" ]; then printf '%s' "$found"; return 0; fi
  done
}

strictest_verdict() {
  local line asked=""
  while IFS= read -r line; do
    case "$line" in
      "deny "*) printf '%s\n' "$line"; return 0 ;;
      "ask "*) [ -n "$asked" ] || asked="$line" ;;
      "") ;;
      *) printf 'deny guard-secrets could not read what its own policy decided, so it refuses rather than guess.\n'; return 0 ;;
    esac
  done
  [ -z "$asked" ] || printf '%s\n' "$asked"
}

verdict_said() {
  local verdict="$1" decision reason
  [ -n "$verdict" ] || return 0
  decision="${verdict%% *}"
  reason="$(printf '%s' "${verdict#* }" | hook_escaped)"
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"%s","permissionDecisionReason":"%s"}}\n' \
    "$decision" "$reason"
}
