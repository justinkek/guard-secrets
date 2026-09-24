#!/usr/bin/env bash

. "$(dirname "$0")/policy.sh"

repository="$(mktemp -d)"
git -C "$repository" init --quiet
printf 'build/\n' > "$repository/.gitignore"

printf "Test group: an env file is refused, read or written\n"

assert_decides "reading .env" deny "$(secret_file_verdict read "$repository/.env" "$repository" Read)"
assert_decides "writing .env" deny "$(secret_file_verdict write "$repository/.env" "$repository" Write)"
assert_decides "reading .env.local" deny "$(secret_file_verdict read "$repository/.env.local" "$repository" Read)"
assert_decides "reading .env.production in a subdirectory" deny \
  "$(secret_file_verdict read "$repository/deploy/.env.production" "$repository" Read)"

printf "\nTest group: the four example names hold no secret\n"

for name in .env.example .env.sample .env.template .env.dist; do
  assert_decides "reading $name" nothing "$(secret_file_verdict read "$repository/$name" "$repository" Read)"
  assert_decides "writing $name" nothing "$(secret_file_verdict write "$repository/$name" "$repository" Write)"
done

printf "\nTest group: a name that only resembles one is not one\n"

assert_decides "environment.ts" nothing "$(secret_file_verdict read "$repository/environment.ts" "$repository" Read)"
assert_decides "a file named env" nothing "$(secret_file_verdict read "$repository/env" "$repository" Read)"
assert_decides "an .envrc" nothing "$(secret_file_verdict read "$repository/.envrc" "$repository" Read)"
assert_decides "no path at all" nothing "$(secret_file_verdict read "" "$repository" Read)"

printf "\nTest group: a write to a gitignored file asks first\n"

assert_decides "writing into an ignored directory" ask \
  "$(secret_file_verdict write "$repository/build/out.txt" "$repository" Write)"
assert_decides "reading from one is left alone" nothing \
  "$(secret_file_verdict read "$repository/build/out.txt" "$repository" Read)"
assert_decides "writing a tracked path is left alone" nothing \
  "$(secret_file_verdict write "$repository/src/main.sh" "$repository" Write)"
assert_decides "writing outside any repository is left alone" nothing \
  "$(secret_file_verdict write "/nowhere/at/all.txt" "/nowhere" Write)"

printf "\nTest group: the settings reach the policy\n"

assert_decides "the gate switched off asks nothing" nothing \
  "$(GUARD_SECRETS_GITIGNORE_GATE=off secret_file_verdict write "$repository/build/out.txt" "$repository" Write)"
assert_decides "and still refuses an env file" deny \
  "$(GUARD_SECRETS_GITIGNORE_GATE=off secret_file_verdict write "$repository/.env" "$repository" Write)"
assert_decides "an exemption added reads that name" nothing \
  "$(GUARD_SECRETS_ENV_FILE_EXEMPTIONS='.env.example .env.defaults' secret_file_verdict read "$repository/.env.defaults" "$repository" Read)"
assert_decides "and one left out is refused again" deny \
  "$(GUARD_SECRETS_ENV_FILE_EXEMPTIONS='.env.defaults' secret_file_verdict read "$repository/.env.example" "$repository" Read)"

rm -rf "$repository"
counted
