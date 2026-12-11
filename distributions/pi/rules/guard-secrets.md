# Credentials

Before staging anything, look at what you are about to stage. A credential
file - an environment file, a private key, a service account, a registry
login - is never staged, never committed and never printed back.

Where a value that looks like a credential is already in a file you are
editing, say where it is rather than repeating it. A secret quoted into a
reply, a commit message or a pull request is a secret published.

A credential a task genuinely needs is asked for through the agent's own
credential prompt, never pasted into the conversation and never written into
a file the repository tracks.

If you find one already committed, say so plainly and name the file. Treat it
as leaked: it has to be rotated, and removing it from the tree does not undo
that.
