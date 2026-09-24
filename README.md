# guard-secrets

(audience: humans)

Keeps credentials out of the transcript and the repository.

Whatever an agent reads lands in the transcript, and whatever it writes can end
up committed. This plugin refuses the tool calls that would put a credential in
either place, before they run. Three of its policies refuse outright; one asks.

## What it refuses

| Policy | Refused | Left alone |
| --- | --- | --- |
| env files | reading or writing `.env` or `.env.*`, through a file tool, a shell patch or a Codex patch | `.env.example`, `.env.sample`, `.env.template`, `.env.dist` |
| credential stores | the macOS Keychain (`find-generic-password`, `dump-keychain`, `security export` and the rest), `secret-tool` and `keyctl`, reading or storing, however the command is wrapped | the bare word `security`, in a commit message or a path |
| secret files read from the shell | `grep`, `rg`, `jq`, `awk`, `find`, `ls` and the other readers a permission deny rule does not recognise, naming `.env`, `.pem`, `.key`, `id_rsa`, `.npmrc`, `~/.ssh`, `~/.aws` or `credentials` | a quoted search pattern, and `cat`, `head`, `tail` and `sed`, which deny rules already cover |
| environment variables | `printenv`, `env`, `set`, `export -p`, `declare -x` with nothing after them; `printenv`, `echo` or `printf` of a variable whose name holds `SECRET`, `TOKEN`, `PASSWORD`, `API_KEY` or one of nine other words | `printenv HOME`, `echo $PATH`, a name inside single quotes |

And it asks before a write to a file `git check-ignore` matches. That one is
about being seen rather than about secrecy: the edit would not show in
`git status`, so nobody reviewing the change would see it.

The match is coarse on purpose. A command naming `credentials-backup` is
refused along with one reading `credentials`, because a refusal costs a
rephrase and a leak cannot be taken back.

## Settings

Every list above is a setting, so a team whose deny rules already cover `rg`, or
whose secrets live in `.kube/config`, changes the list rather than the plugin.

| Setting | What it holds |
| --- | --- |
| `GUARD_SECRETS_SENSITIVE_NAMES` | the words a secret variable's name holds |
| `GUARD_SECRETS_SECRET_PATHS` | what a secret file's path holds |
| `GUARD_SECRETS_ENV_FILE_EXEMPTIONS` | the env file names that hold no secret |
| `GUARD_SECRETS_UNCOVERED_COMMANDS` | the shell readers your deny rules do not cover |
| `GUARD_SECRETS_GITIGNORE_GATE` | `off` stops the ask before a write to a gitignored file |

The settings skill writes them to `~/.guard-secrets/settings`, and says what
each one is set to.

## When another plugin allows the call

A deny here is never undone by another plugin's allow. Claude Code takes the
strictest answer across every hook on a call, and the ai-plugin-sdk holds the
same rule on Pi.

## Installing

[INSTALL.md](INSTALL.md) has a page per client, and
[COMPATIBILITY.md](COMPATIBILITY.md) says what runs where. Every refusal is a
hook, so a client that runs no hooks gets nothing from this plugin.
