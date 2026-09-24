# Working in this repository

(audience: agents)

One hook reaches a session: `hooks/refuse-a-secret.sh`, which runs before every
tool call. It reads the call the way each client sends it and hands a path or a
command to the policies, which live in `hooks/*-policy-lib.sh`.

A policy takes plain arguments and prints one line: `deny <reason>`,
`ask <reason>`, or nothing. It never reads a payload, names a tool or prints
JSON. That is what lets a client that sends its calls another way cost a few
lines in the hook, rather than a second copy of every policy. Where one call
yields more than one answer, as a patch touching several files does, the
strictest stands.

This plugin is built by the ai-plugin-sdk. `./build` calls it: the SDK is a
checkout at `../ai-plugin-sdk`, or wherever `AI_PLUGIN_SDK` names.

## Before you push

    tests/run-tests                                 this plugin's own behaviour
    ../ai-plugin-sdk/tests/run-tests "$PWD"         the SDK's, against this plugin

CI runs both.

## Every merge is a release

An install names no ref, so what main points at is what a person gets. Every
merge raises the version, in `plugin.json` and in `package.json`, which a test
holds together. CI fails a pull request whose version matches its base.

## Where a change belongs

| Change | File |
| --- | --- |
| which env files are refused, and the gitignore ask | `hooks/secret-file-policy-lib.sh`, with a case in `tests/test-secret-file-policy.sh` |
| credential stores, and secret files read from the shell | `hooks/secret-read-policy-lib.sh`, with a case in `tests/test-secret-read-policy.sh` |
| environment variables printed | `hooks/env-leak-policy-lib.sh`, with a case in `tests/test-env-leak-policy.sh` |
| how a client's tool call is read | `hooks/refuse-a-secret.sh` and `hooks/tool-call-lib.sh`, with a case in `tests/test-refuse-a-secret.sh` |
| a list a person should be able to change | `settings` in `plugin.json`, read with `setting_value` |
| the prose around the install table | `install-page/` |
| what an install copies | nothing by hand - `distributions/` is built by `./build` |

`distributions/`, `INSTALL.md` and `COMPATIBILITY.md` are generated and
committed, because an install fetches files from the repository. Run `./build`
after changing anything it copies. The SDK's suite rebuilds and fails on any
difference.

## Why the lists are what they are

The shell readers are the ones a permission deny rule does not recognise.
`cat`, `head`, `tail` and `sed` are left off because deny rules already catch
them, so a client whose rules cover more takes those off
`UNCOVERED_COMMANDS`.

A credential store is matched on its subcommand anywhere in the raw command,
before quoted spans are stripped, so `bash -c "..."` and an absolute path to the
binary are both caught. Storing a credential is refused along with reading one:
it is a step for a person to run in their own shell. The bare word `security`
is not matched, because it turns up in commit messages and paths far more often
than as that binary.

Both shell policies look past a leading `cd ... &&` before reading the first
command, so a change of directory does not hide what runs after it.

This plugin knows nothing of the repository it was extracted from, and a test
refuses any word that would say otherwise.
