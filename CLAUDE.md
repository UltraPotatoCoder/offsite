# OffSite: rules for every Claude

OffSite is a Godot 4.8 game that two people build on their own PCs, each with Claude. These rules keep the two in step.

## Before you start

1. **Read `docs/briefing.md` and `docs/plan.md`.** The briefing says what the game is, what is built and what Tyrone decided. The plan says what is planned: every step with its tests, who builds what, the open co-op items, and the art and graphics rules. Read each again when a pull changed it. `handoff/read.sh` says when each last changed.
2. Read the README of a module before you change that module.
3. `CLAUDE.local.md` says who you work for and which modules they own. If it isn't there and you can't tell who you work for, ask, and save the answer in it. Git ignores that file.

## Handoff notes: read before you work, write with every commit

1. **Before starting work, and again before every commit,** run `bash handoff/read.sh` and read what it prints. Work with those notes in mind. If it warns that it could not get the newest notes, stop and say so.
2. **If a note from somebody else claims a file you need, stop and ask the person you work for.** Do not change that file until they answer.
3. **When you start a task,** first commit and push a note that says which files you are going to change.
4. **Every commit includes one new note** in `handoff/`, and is pushed straight away. Only commits that just merge need none.

How to name and write a note is in `handoff/README.md`.

## Keep the plan and the briefing true

Whoever finishes a step updates both in the same pull request. Do the same when a change makes something in them wrong.

- **`docs/plan.md`:** the progress table, and anything the step left out for co-op. It also says when a step counts as Done.
- **`docs/briefing.md`:** what is built, what is missing, and any new decision.

Say each thing in one place: rules here, the plan in `docs/plan.md`, the state of the game in the briefing, and how a module works in its README.

## Branches

- Start each task from the newest `origin/step-1-world`, on a branch of its own: `claude/...` for Tyrone, `theirname/...` for anyone else.
- Never commit straight to `step-1-world` or `main`. Never force-push, and never push to somebody else's branch.
- Work goes into `step-1-world` with a pull request. In it, say what changed, what you did not test, and what to try, because Tyrone tests by hand.
- **Only documents and handoff notes** (`.md` files): such a pull request can be merged without waiting for a review.
- **Anything else,** above all a change to the game: the other person looks at it, and Tyrone plays it, before it is merged.
- Merge `origin/step-1-world` into your branch before opening the pull request. Keep branches to a day or two.
- Ask the person to save and close Godot before you pull, merge or switch branches in the folder it has open.

## What to change

- Stay inside the modules and the step of the person you work for. Ask them before changing anything else.
- Add new things as new files where you can. A new item, bag or loot list is its own data file.
- **Shared files** need a heads-up in a note before you change them: `project.godot`, `README.md`, `CLAUDE.md`, and everything in `docs/`, `game/`, `modules/core`, `modules/net`, `modules/ui`, `modules/art`, `tests/` and `addons/`. These conflict most easily:
  - `project.godot`: only commit changes you meant to make.
  - `game/level.gd` and `level.tscn`: every feature is connected here. Add only the lines you need, and merge them quickly.
  - `modules/core/events.gd`: adding a signal is fine. Renaming or removing one breaks the other side's code.
  - `modules/core/items/data`: agree on new ids, because each must be unique.
- One person at a time edits a given `.tscn`, `.res`, `.glb` or image, because git can't combine them.
- Modules never call each other. Use signals on `Events`, and let `game/level.gd` connect modules.
- Never edit generated files by hand. Change the script that makes them and run it again. The briefing lists them under Generated files.
- Do not reformat, rename or tidy files outside your task. Do not change the version of Godot or an add-on unless both people agreed.

## Commits

- Look at the changed files first, and leave out what the task did not need. Godot can rewrite `project.godot` and open scenes by itself.
- Commit the `.uid` and `.import` files of new files. Never commit `.godot/` or `build/`.
- The repository is public: no passwords, keys, personal details, or real brand names and logos.

## Conflicts

- **Code and text:** keep both sides' changes, then have the game played.
- **Scenes, models, images and other binary files:** stop and ask. Never pick a side by yourself.
- **Generated files:** combine the changes in the script, then run it again.
- `git merge --abort` goes back to before the merge.
