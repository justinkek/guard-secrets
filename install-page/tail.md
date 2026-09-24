## Which version is installed

    claude plugin list

ZCode lists it in Settings, Marketplace instead, and any session can be asked:
every skill says the version it was built from.

## Where the refusal runs

Every refusal is a hook that runs before a tool call. A client that runs no
hooks installs the plugin and refuses nothing.

Codex hands the hook its shell commands and its patches, so an env file written
through either is refused there. Pi hands it its own read, edit, write and bash
calls, and asks you in place of an ask, blocking the call when nobody is there
to answer.

## What a removal leaves behind

Nothing: the uninstall steps remove the directory the plugin keeps to itself,
`~/.guard-secrets`, along with the plugin.
