# Make read.sh get every branch, and warn when it can't

- **Who:** tyrone, branch `claude/project-thread-r9zbzm`
- **Changed:** `handoff/read.sh` gets every branch, also in a copy that tracks only one. Before, such a copy missed the notes on other branches and did not say so. If it can't reach GitHub, it shows a warning and no notes, and stops with an error. At the end it says when the briefing and the plan last changed.
- **Shared files:** `CLAUDE.md`, two sentences: `read.sh` covers both documents, and stop if it warns. `handoff/README.md` says the same.
- **Not tested:** on Windows. It was run on Linux, in two copies that track one branch, and without a connection.
- **Next:** Nothing
- **For you:** until this is in your branch, a copy that tracks one branch needs `git fetch origin '+refs/heads/*:refs/remotes/origin/*'` before `read.sh`. After that, the first line `read.sh` prints must start with `=== UP TO DATE`.
