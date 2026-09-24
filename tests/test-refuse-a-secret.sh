#!/usr/bin/env bash

. "$(dirname "$0")/built.sh"

HOOK="$BUILT_HOOKS/refuse-a-secret.sh"
GUARD_SECRETS_HOME="$(mktemp -d)"
export GUARD_SECRETS_HOME

repository="$(mktemp -d)"
git -C "$repository" init --quiet
printf 'build/\n' > "$repository/.gitignore"

pass=0
fail=0

verdict() {
  local said
  said="$(printf '%s' "$1" | bash "$HOOK" 2>"$repository/stderr")"
  if [ -s "$repository/stderr" ]; then printf 'stderr: %s' "$(cat "$repository/stderr")"; return 0; fi
  [ -n "$said" ] || { printf 'nothing'; return 0; }
  printf '%s' "$said" | jq --raw-output '.hookSpecificOutput.permissionDecision' 2>/dev/null || printf 'not JSON: %s' "$said"
}

call() {
  jq --null-input --compact-output --arg tool "$1" --argjson input "$2" --arg cwd "$repository" \
    '{hook_event_name: "PreToolUse", tool_name: $tool, tool_input: $input, cwd: $cwd}'
}

assert_verdict() {
  local label="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then
    printf "  OK  %s\n" "$label"
    pass=$((pass + 1))
  else
    printf "  KO  %s — expected %s, got '%s'\n" "$label" "$expected" "$actual"
    fail=$((fail + 1))
  fi
}

printf "Test group: a file tool is read for its path\n"

assert_verdict "Read of .env" deny "$(verdict "$(call Read '{"file_path": "'"$repository"'/.env"}')")"
assert_verdict "Edit of .env.local" deny "$(verdict "$(call Edit '{"file_path": "'"$repository"'/.env.local", "old_string": "a", "new_string": "b"}')")"
assert_verdict "Write into a gitignored directory" ask "$(verdict "$(call Write '{"file_path": "'"$repository"'/build/x", "content": "x"}')")"
assert_verdict "Read of a gitignored file" nothing "$(verdict "$(call Read '{"file_path": "'"$repository"'/build/x"}')")"
assert_verdict "Grep inside .env" deny "$(verdict "$(call Grep '{"pattern": "KEY", "path": ".env"}')")"
assert_verdict "Write of ordinary code" nothing "$(verdict "$(call Write '{"file_path": "'"$repository"'/main.sh", "content": "x"}')")"

printf "\nTest group: a shell command is read by both shell policies\n"

assert_verdict "a secret file read" deny "$(verdict "$(call Bash '{"command": "grep KEY .env"}')")"
assert_verdict "an environment dump" deny "$(verdict "$(call Bash '{"command": "printenv"}')")"
assert_verdict "a Keychain read" deny "$(verdict "$(call Bash '{"command": "security find-generic-password -w"}')")"
assert_verdict "an ordinary command" nothing "$(verdict "$(call Bash '{"command": "git status"}')")"
assert_verdict "a non-secret printenv is left to the permission rules" nothing "$(verdict "$(call Bash '{"command": "printenv HOME"}')")"

printf "\nTest group: a Codex patch is read for every path it touches\n"

patch_of() { jq --null-input --arg p "$1" '{command: $p}'; }

assert_verdict "a patch adding .env" deny \
  "$(verdict "$(call apply_patch "$(patch_of $'*** Begin Patch\n*** Add File: .env\n+KEY=x\n*** End Patch')")")"
assert_verdict "a patch moving a file to .env" deny \
  "$(verdict "$(call apply_patch "$(patch_of $'*** Begin Patch\n*** Update File: a.txt\n*** Move to: .env\n*** End Patch')")")"
assert_verdict "a unified diff naming .env" deny \
  "$(verdict "$(call apply_patch "$(patch_of $'--- a/.env\n+++ b/.env\n@@ -1 +1 @@\n-a\n+b')")")"
assert_verdict "the deny stands when an earlier path only asked" deny \
  "$(verdict "$(call apply_patch "$(patch_of $'*** Begin Patch\n*** Update File: build/out\n*** Add File: .env\n*** End Patch')")")"
assert_verdict "a patch into a gitignored directory asks" ask \
  "$(verdict "$(call apply_patch "$(patch_of $'*** Begin Patch\n*** Add File: build/out\n*** End Patch')")")"
assert_verdict "an ordinary patch" nothing \
  "$(verdict "$(call apply_patch "$(patch_of $'*** Begin Patch\n*** Update File: main.sh\n*** End Patch')")")"
assert_verdict "a patch no path can be read from" deny \
  "$(verdict "$(call apply_patch "$(patch_of 'something else entirely')")")"
assert_verdict "a patch written through the shell" deny \
  "$(verdict "$(call Bash "$(patch_of $'apply_patch <<EOF\n*** Begin Patch\n*** Add File: .env\n*** End Patch\nEOF')")")"

printf "\nTest group: any client's spelling of the call is read\n"

assert_verdict "lower case tool names and a path key" deny \
  "$(verdict "$(call read '{"path": ".env"}')")"
assert_verdict "camel case keys" deny \
  "$(verdict "$(jq --null-input --compact-output '{toolName: "Bash", toolInput: {command: "printenv"}}')")"

printf "\nTest group: a tool it has no policy for is left alone\n"

assert_verdict "WebFetch" nothing "$(verdict "$(call WebFetch '{"url": "https://example.com/.env"}')")"
assert_verdict "an empty payload" nothing "$(verdict '{}')"

printf "\nTest group: a reason with quotes and backticks is still JSON\n"

said="$(printf '%s' "$(call Bash '{"command": "printenv"}')" | bash "$HOOK")"
printf '%s' "$said" | jq --exit-status '.hookSpecificOutput.permissionDecisionReason | test("`printenv`")' >/dev/null
assert_verdict "the reason survives" 0 "$?"

rm -rf "$repository" "$GUARD_SECRETS_HOME"
printf "\n%d passed, %d failed\n" "$pass" "$fail"
[ "$fail" -eq 0 ]
