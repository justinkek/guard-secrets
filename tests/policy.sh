#!/usr/bin/env bash

# The policies are functions a hook sources, so a test sources the same built
# libraries and asks them directly. Settings come from the environment alone:
# the home is a directory nobody has written a settings file into.

. "$(dirname "${BASH_SOURCE[0]}")/built.sh"

GUARD_SECRETS_HOME="$(mktemp -d)"
export GUARD_SECRETS_HOME

. "$BUILT_HOOKS/lib/settings.sh"
. "$BUILT_HOOKS/lib/command-line-lib.sh"
. "$BUILT_HOOKS/lib/tool-call-lib.sh"
. "$BUILT_HOOKS/lib/secret-file-policy-lib.sh"
. "$BUILT_HOOKS/lib/secret-read-policy-lib.sh"
. "$BUILT_HOOKS/lib/env-leak-policy-lib.sh"

pass=0
fail=0

decided() { printf '%s' "${1%% *}"; }

assert_decides() {
  local label="$1" expected="$2" verdict="$3" actual
  actual="$(decided "$verdict")"
  [ -n "$actual" ] || actual="nothing"
  if [ "$expected" = "$actual" ]; then
    printf "  OK  %s\n" "$label"
    pass=$((pass + 1))
  else
    printf "  KO  %s — expected %s, got '%s'\n" "$label" "$expected" "$verdict"
    fail=$((fail + 1))
  fi
}

counted() {
  rm -rf "$GUARD_SECRETS_HOME"
  printf "\n%d passed, %d failed\n" "$pass" "$fail"
  [ "$fail" -eq 0 ]
}
