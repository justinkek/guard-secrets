<h1 align="center">guard-secrets</h1>

<p align="center">a credential never reaches the repository</p>

## 1. What it is

`rules/guard-secrets.md` states what happens around a credential: never staged, never committed, never printed back, asked for through the agent's own credential prompt, and treated as leaked once it has been committed.

`hooks/guard-secrets.sh` denies a `git add` that names a credential file, and an edit or write to one.

## 2. How it works

| File | When it runs | What it does |
| --- | --- | --- |
| `rules/guard-secrets.md` | session start | states the rules |
| `hooks/guard-secrets.sh` | before a `git add`, edit or write | denies a credential file |

`SECRET_FILES` is the list of names a credential lives in - environment files, private keys, service accounts, registry logins - as globs, tried on the whole path and on its last part. A project adds its own.

Quoting a secret into a reply is judgement rather than syntax, so that stays a rule in the file.

## 3. Install

<!-- ai-plugin-sdk install -->

Copy/paste into your CLI prompt:

```text
Install the guard-secrets plugin from https://github.com/justinkek/guard-secrets, refer to the repo's INSTALL.md for instructions.
```

Or 🔗 [check the installation instructions](INSTALL.md).

See 🔗 [product compatibility](COMPATIBILITY.md) for what installation,
hooks and reloads support on each product and surface.

<!-- ai-plugin-sdk install end -->

## 4. Tests

    tests/run-tests

The plugin's own behaviour is above. The SDK's suite runs against it too:

    ../ai-plugin-sdk/tests/run-tests "$PWD"
