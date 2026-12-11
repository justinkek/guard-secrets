#!/usr/bin/env bash

REPOSITORY="$(cd "$(dirname "$0")/.." && pwd)"
BUILT="${GUARD_SECRETS_BUILT:-$REPOSITORY/distributions}"
GUARD="$BUILT/claude/hooks/guard-secrets.sh"
RULES="$BUILT/claude/rules/guard-secrets.md"

pass=0
fail=0

bash_verdict() {
  jq --null-input --arg command "$1" \
    '{tool_name:"Bash",tool_input:{command:$command}}' | bash "$GUARD"
}

write_verdict() {
  jq --null-input --arg path "$1" \
    '{tool_name:"Write",tool_input:{file_path:$path,content:"x"}}' | bash "$GUARD"
}

check() {
  local label="$1" want="$2" output="$3"
  if printf '%s' "$output" | grep --quiet --fixed-strings '"deny"'; then
    if [ "$want" = deny ]; then
      printf "  OK  %s\n" "$label"
      pass=$((pass + 1))
    else
      printf "  KO  %s — the guard refused it\n" "$label"
      fail=$((fail + 1))
    fi
  elif [ "$want" = allow ]; then
    printf "  OK  %s\n" "$label"
    pass=$((pass + 1))
  else
    printf "  KO  %s — the guard let it through\n" "$label"
    fail=$((fail + 1))
  fi
}

printf "Test group: a credential file is never staged\n"

check "an environment file" deny "$(bash_verdict 'git add .env')"
check "one with a suffix" deny "$(bash_verdict 'git add config/.env.production')"
check "a private key" deny "$(bash_verdict 'git add keys/server.pem')"
check "an ssh key by name" deny "$(bash_verdict 'git add id_ed25519')"
check "a service account" deny "$(bash_verdict 'git add infra/service-account-prod.json')"
check "a registry login" deny "$(bash_verdict 'git add .npmrc')"
check "a quoted path" deny "$(bash_verdict "git add '.env'")"
check "one among several files" deny "$(bash_verdict 'git add src/a.ts .env')"
check "a sweep after a plain add" deny "$(bash_verdict 'git add src/a.ts && git add .env')"

printf "\nTest group: an ordinary file is left alone\n"

check "source" allow "$(bash_verdict 'git add src/a.ts')"
check "a file whose name only resembles one" allow "$(bash_verdict 'git add environment.ts')"
check "a flag rather than a path" allow "$(bash_verdict 'git add -p src/a.ts')"
check "a command that is not an add" allow "$(bash_verdict 'git status')"

printf "\nTest group: a credential file is never written either\n"

check "writing an environment file" deny "$(write_verdict /repo/.env)"
check "writing a key" deny "$(write_verdict /repo/keys/server.pem)"
check "writing source" allow "$(write_verdict /repo/src/a.ts)"

printf "\nTest group: a project can name its own\n"

check "a name the project added" deny \
  "$(GUARD_SECRETS_SECRET_FILES='vault.yml' bash_verdict 'git add vault.yml')"

printf "\nTest group: the guard states none of the rules itself\n"

if grep --quiet --fixed-strings -e '/guard-secrets.md states' "$GUARD"; then
  printf "  OK  the guard points a refusal back at the rules\n"
  pass=$((pass + 1))
else
  printf "  KO  the guard points a refusal back at the rules\n"
  fail=$((fail + 1))
fi

if grep --quiet --fixed-strings -e 'has to be rotated' "$RULES"; then
  printf "  OK  the rules say a committed secret is leaked\n"
  pass=$((pass + 1))
else
  printf "  KO  the rules say a committed secret is leaked\n"
  fail=$((fail + 1))
fi

printf "\n%d passed, %d failed\n" "$pass" "$fail"
[ "$fail" -eq 0 ]
