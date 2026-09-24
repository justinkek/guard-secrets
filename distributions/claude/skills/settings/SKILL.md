---
name: settings
description: Change guard-secrets's settings
---

# guard-secrets settings

Settings are stored in `~/.guard-secrets/settings` with one `key = value` a line.
Blank lines and lines opening with `#` are ignored, and the last assignment of a key is the one that counts.

| Key | Default | What it does, and what to say when setting it |
| --- | --- | --- |
| `GUARD_SECRETS_STOP_NOTE_DIRECTORY` | `~/.guard-secrets/state/notes` | where a turn's notes are written |
| `GUARD_SECRETS_UPDATE_CHECK` | `on` | asks once a day whether a newer version is out |
| `GUARD_SECRETS_UPDATE_CHECK_DAYS` | `1` | days between those asks |
| `GUARD_SECRETS_VERSION_SOURCE` | `https://raw.githubusercontent.com/justinkek/guard-secrets/main/package.json` | where the update check reads the published version from |
| `GUARD_SECRETS_SENSITIVE_NAMES` | `SECRET TOKEN PASSWORD PASSWD CREDENTIAL PASSPHRASE PRIVATE_KEY API_KEY APIKEY ACCESS_KEY SIGNING_KEY ENCRYPTION_KEY MASTER_KEY` | an environment variable whose name holds one of these words, in any case, is never printed |
| `GUARD_SECRETS_SECRET_PATHS` | `.env .pem .key id_rsa id_ed25519 .npmrc .netrc /.ssh /.aws /.config/gcloud credentials` | a shell command that names a path holding one of these is refused |
| `GUARD_SECRETS_ENV_FILE_EXEMPTIONS` | `.env.example .env.sample .env.template .env.dist` | env file names that hold no secret and may be read and written |
| `GUARD_SECRETS_UNCOVERED_COMMANDS` | `grep egrep fgrep rg awk strings od xxd nl tac find jq diff ls readlink wc command` | the shell commands checked for a secret path, which should be every reader your own deny rules do not already cover |
| `GUARD_SECRETS_GITIGNORE_GATE` | `on` | asks before a write to a gitignored file, which would not show in git status |

`GUARD_SECRETS_HOME` moves the settings file and the state under it together.

## Before writing anything

Read the steps below. Where they say no hook runs, write no
file: follow them instead, since nothing would read what you wrote.

## How to update settings

Run this once per key, and edit no file yourself:

```
bash "${CLAUDE_PLUGIN_ROOT}/set-setting.sh" <key> <value>
```

It creates the file if it is not there, puts the new value where the old one
was, and leaves the rest of the file as it is, comments included. It writes
nothing and says what the setting takes when the value is one it cannot take,
so pass on what it says rather than trying again.

Where the file already holds a value for the key, say so before running it,
since the hooks read it as the default.

## How to apply settings

The steps below say what reads the file here, and what to do so the session
reads the new copy.

## Inform the user of their settings

Name each key the file sets, and the default above for keys that are unset / empty.

A key another setting has turned off keeps its value and says so in the parenthesis, naming the key and the value that turned it off:

| Key                                        | Value |
| ------------------------------------------ | ----- |
| `GUARD_SECRETS_UPDATE_CHECK` | `off` (set) |
| `GUARD_SECRETS_UPDATE_CHECK_DAYS` | `1` (set - n.a. because `GUARD_SECRETS_UPDATE_CHECK` is set to `off`) |

One pair does this. `GUARD_SECRETS_UPDATE_CHECK = off` asks nothing, so `GUARD_SECRETS_UPDATE_CHECK_DAYS` throttles nothing.

## What not to do

Do not edit what a hook prints to change a value. The hook rewrites it from
whatever is configured, every time it runs.

Do not export a variable in a shell to make a change stick: it lasts as long as
that shell. An environment variable set on a cloud environment is a different
thing, and the steps below say when it is the right one.

## The steps for this install

One install serves several clients. Read the signatures, then follow the
steps under the one that matches.

### Claude Code, on your machine

A plugin directory under `~/.claude/plugins`, and a project directory you can
write to. Everything works, and settings persist.

The hooks read the file every time they run, so a change takes effect at once.
Whatever this session was given at its start was given with the old value, so
run the reload skill to be given it again with the new one.

### ZCode

A plugin cached under `~/.zcode`, and no `~/.claude/plugins`. Everything works
as it does on Claude Code, and settings persist, but the window that installed
it is ZCode's own.

The hooks read the file every time they run, so a change takes effect at once.
Whatever this session was given at its start was given with the old value, so
run the reload skill to be given it again with the new one.

### Claude Chat

Skills under `/mnt/skills/plugins/`, no plugin directory, and no
`~/.guard-secrets` written by anything but you. No hook runs, so nothing
reads a settings file, and what a session start hook would print only arrives
when the reload skill prints it.

No hook runs here, so nothing reads the file and none is worth writing.

A setting still holds for this conversation: say what it changes and how,
restate the part it changes with the new value, and follow it from your next
reply. Say that it lasts until this conversation ends.

To keep it, put the text the reload skill prints in a preference or a custom
style with the value already changed. It can be edited before it is pasted in.

### Claude Cowork

A plugin directory under `~/.claude/plugins`, with `~/.guard-secrets/state`
written this session. Every hook runs, and the container is discarded when the
session ends.

The hooks read the file every time they run, so a change takes effect at once,
and the reload skill prints with the new value.

The file is written inside the session's container, which is discarded when the
session ends, so say the setting lasts as long as this session does.

## Note

Rendered from guard-secrets 0.1.0. Say that version when asked which one is
installed, and say it is the version this file was built from rather than one
read off disk.

Generated by the ai-plugin-sdk build. Edit the plugin's own sources instead.
