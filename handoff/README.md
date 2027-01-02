# Handoff notes

Every commit comes with a short note here, so that whoever works on the game next, a person or their Claude, knows what changed and what is coming. Each note is its own new file, because one shared file would conflict all the time.

## Read

Before starting work, and again before every commit:

```
bash handoff/read.sh
```

It gets the newest version of every branch from GitHub, also in a copy that tracks only one, and prints the notes. If it can't, it shows a warning and no notes. On Windows, run it in Git Bash. It changes none of your files.

- **In progress** notes are on branches that are not in `step-1-world` yet. The newest note of each branch says which files that branch is going to change. Leave those files alone.
- **Finished** notes are in `step-1-world`. Follow what they ask of you.

If you need a file that somebody else's note claims, stop and ask the person you work for. They agree with the other person who goes first.

## Write

1. **When you start a task**, commit a note on your new branch before changing anything else, and push it. It claims the files you are going to change.
2. **With every commit after that**, add a note to the same commit, and push straight away. Nobody can read a note that is not pushed.
3. **When a branch is finished**, write "Nothing" under Next. That gives up its claims.

Name the file `YYYY-MM-DD-HHMM-who-topic.md`, with the time in UTC (`date -u +%Y-%m-%d-%H%M`), for example `2027-01-05-1830-tyrone-campfire.md`.

Never change or delete a note that is already pushed. Write a new one that corrects it. A commit that only merges needs no note. This repository is public, so leave out personal details.

## Template

Keep it under about 150 words. Write "None" or "Nothing" instead of leaving a line out.

```markdown
# What this commit does, in one line

- **Who:** tyrone, branch `claude/campfire`
- **Changed:** what is different now, and the files or folders
- **Shared files:** the ones from the list in CLAUDE.md that this commit changes, and what in them
- **Not tested:** what nobody has played or checked yet
- **Next:** what comes after this on the same branch, and the files it will change
- **For you:** what the other side must do or avoid
```
