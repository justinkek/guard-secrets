#!/usr/bin/env bash

. "$(dirname "$0")/policy.sh"

printf "Test group: a dump of the whole environment is refused\n"

assert_decides "printenv" deny "$(env_leak_verdict 'printenv')"
assert_decides "printenv into a pipe" deny "$(env_leak_verdict 'printenv | sort')"
assert_decides "printenv -0" deny "$(env_leak_verdict 'printenv -0')"
assert_decides "env" deny "$(env_leak_verdict 'env')"
assert_decides "env into a pipe" deny "$(env_leak_verdict 'env | grep AWS')"
assert_decides "env -0" deny "$(env_leak_verdict 'env -0')"
assert_decides "set" deny "$(env_leak_verdict 'set')"
assert_decides "export" deny "$(env_leak_verdict 'export')"
assert_decides "export -p" deny "$(env_leak_verdict 'export -p')"
assert_decides "declare -x" deny "$(env_leak_verdict 'declare -x')"
assert_decides "after a cd" deny "$(env_leak_verdict 'cd /tmp && printenv')"

printf "\nTest group: the same commands that dump nothing are left alone\n"

assert_decides "env running a command" nothing "$(env_leak_verdict 'env NODE_ENV=test npm test')"
assert_decides "set -e" nothing "$(env_leak_verdict 'set -euo pipefail')"
assert_decides "export assigning" nothing "$(env_leak_verdict 'export PATH=/usr/bin')"
assert_decides "declare -a" nothing "$(env_leak_verdict 'declare -a list')"

printf "\nTest group: one variable is refused when its name says it holds a secret\n"

assert_decides "printenv GITHUB_TOKEN" deny "$(env_leak_verdict 'printenv GITHUB_TOKEN')"
assert_decides "printenv in lower case" deny "$(env_leak_verdict 'printenv aws_secret_access_key')"
assert_decides "printenv HOME" nothing "$(env_leak_verdict 'printenv HOME')"
assert_decides 'echo $OPENAI_API_KEY' deny "$(env_leak_verdict 'echo $OPENAI_API_KEY')"
assert_decides 'echo ${DB_PASSWORD}' deny "$(env_leak_verdict 'echo "${DB_PASSWORD}"')"
assert_decides 'printf with a signing key' deny "$(env_leak_verdict 'printf "%s\n" "$GPG_SIGNING_KEY"')"
assert_decides 'echo $HOME' nothing "$(env_leak_verdict 'echo $HOME')"
assert_decides 'a single-quoted name is never expanded' nothing "$(env_leak_verdict "echo 'set \$GITHUB_TOKEN first'")"
assert_decides 'a command that is neither echo nor printf' nothing "$(env_leak_verdict 'curl -H "Authorization: $GITHUB_TOKEN" x')"

printf "\nTest group: every word on the list is one\n"

for word in SECRET TOKEN PASSWORD PASSWD CREDENTIAL PASSPHRASE PRIVATE_KEY API_KEY APIKEY ACCESS_KEY SIGNING_KEY ENCRYPTION_KEY MASTER_KEY; do
  assert_decides "MY_${word}_VALUE" deny "$(env_leak_verdict "printenv MY_${word}_VALUE")"
done

printf "\nTest group: the setting reaches the policy\n"

assert_decides "a word added is refused" deny \
  "$(GUARD_SECRETS_SENSITIVE_NAMES='TOKEN DSN' env_leak_verdict 'echo $SENTRY_DSN')"
assert_decides "and one taken off is not" nothing \
  "$(GUARD_SECRETS_SENSITIVE_NAMES='DSN' env_leak_verdict 'echo $GITHUB_TOKEN')"

counted
