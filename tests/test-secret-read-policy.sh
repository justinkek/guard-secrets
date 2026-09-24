#!/usr/bin/env bash

. "$(dirname "$0")/policy.sh"

printf "Test group: a credential store is refused, however the command reaches it\n"

assert_decides "a Keychain read" deny "$(secret_read_verdict 'security find-generic-password -s github -w')"
assert_decides "through an absolute path" deny "$(secret_read_verdict '/usr/bin/security find-internet-password -s example.com')"
assert_decides "inside bash -c" deny "$(secret_read_verdict 'bash -c "security find-generic-password -w"')"
assert_decides "a Keychain dump" deny "$(secret_read_verdict 'security dump-keychain -d')"
assert_decides "a Keychain export" deny "$(secret_read_verdict 'security export -k login.keychain')"
assert_decides "a Keychain write" deny "$(secret_read_verdict 'security add-generic-password -s x -w y')"
assert_decides "a Secret Service lookup" deny "$(secret_read_verdict 'secret-tool lookup service github')"
assert_decides "a Secret Service store" deny "$(secret_read_verdict 'secret-tool store --label=x service github')"
assert_decides "a kernel keyring print" deny "$(secret_read_verdict 'keyctl print 12345')"
assert_decides "a kernel keyring pipe" deny "$(secret_read_verdict 'keyctl pipe %user:token')"
assert_decides "the bare word security is not one" nothing "$(secret_read_verdict 'git commit -m "security fix"')"

printf "\nTest group: the readers the deny rules do not recognise are the ones this covers\n"

assert_decides "grep reads a secret file" deny "$(secret_read_verdict 'grep SECRET .env')"
assert_decides "jq reads a credentials file" deny "$(secret_read_verdict 'jq . credentials.json')"
assert_decides "rg reads a private key" deny "$(secret_read_verdict 'rg BEGIN id_rsa')"
assert_decides "awk reads a certificate" deny "$(secret_read_verdict 'awk "{print}" server.pem')"
assert_decides "after a cd" deny "$(secret_read_verdict 'cd deploy && grep TOKEN .npmrc')"
assert_decides "cat is left to the deny rules, which already recognise it" nothing "$(secret_read_verdict 'cat .env')"

printf "\nTest group: a quoted span is a search pattern, not a file being read\n"

assert_decides "a double-quoted pattern" nothing "$(secret_read_verdict 'grep "\.env" README.md')"
assert_decides "a single-quoted pattern" nothing "$(secret_read_verdict "grep '.npmrc' notes.txt")"
assert_decides "the same secret unquoted is a read" deny "$(secret_read_verdict 'grep TOKEN .npmrc')"

printf "\nTest group: a committed example file is readable by design\n"

assert_decides "the example env file" nothing "$(secret_read_verdict 'grep KEY .env.example')"
assert_decides "the template env file" nothing "$(secret_read_verdict 'grep KEY config/.env.template')"

printf "\nTest group: the match is coarse on purpose, and over-refuses rather than under-refuses\n"

assert_decides "a secret anywhere in the command" deny "$(secret_read_verdict 'grep --recursive TOKEN ~/.aws')"
assert_decides "a path that merely holds the word" deny "$(secret_read_verdict 'ls deploy/credentials-backup')"

printf "\nTest group: the settings reach the policy\n"

assert_decides "a command added to the uncovered list is checked" deny \
  "$(GUARD_SECRETS_UNCOVERED_COMMANDS='grep bat' secret_read_verdict 'bat .env')"
assert_decides "and one taken off it is not" nothing \
  "$(GUARD_SECRETS_UNCOVERED_COMMANDS='bat' secret_read_verdict 'grep SECRET .env')"
assert_decides "a path pattern added is refused" deny \
  "$(GUARD_SECRETS_SECRET_PATHS='.kube/config' secret_read_verdict 'grep token ~/.kube/config')"

counted
