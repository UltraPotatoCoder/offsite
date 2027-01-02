# OffSite: rules for every Claude

OffSite is a Godot 4.8 game that two people build on their own PCs, each with Claude. These rules keep the two in step. `README.md` explains the game and its modules. Read it, and the README of a module before you change that module.

If `CLAUDE.local.md` exists, it says who you work for and which modules they own. If you can't tell who you work for, ask.

## Handoff notes: read before you work, write with every commit

1. **Before starting work, and again before every commit,** run `bash handoff/read.sh` and read what it prints. Work with those notes in mind.
2. **If a note from somebody else claims a file you need, stop and ask the person you work for.** Do not change that file until they answer.
3. **When you start a task,** first commit and push a note that says which files you are going to change.
4. **Every commit includes one new note** in `handoff/`, and is pushed straight away. Only commits that just merge need none.

How to name and write a note is in `handoff/README.md`.

## Branches

- Start each task from the newest `origin/step-1-world`, on a branch of its own: `claude/...` for Tyrone, `theirname/...` for anyone else.
- Never commit straight to `step-1-world` or `main`. Never force-push, and never push to somebody else's branch.
- Work goes into `step-1-world` with a pull request. The other person looks at it, and Tyrone plays it, before it is merged. GitHub may suggest another base branch, so set it yourself.
- Merge `origin/step-1-world` into your branch before opening the pull request. Keep branches to a day or two.
- Ask the person to save and close Godot before you pull, merge or switch branches in the folder it has open.

## What to change

- Stay inside the modules of the person you work for. Ask them before changing anything else.
- **Shared files** need a heads-up in a note before you change them: `project.godot`, `README.md`, `CLAUDE.md`, and everything in `game/`, `modules/core`, `modules/net`, `modules/ui`, `modules/art`, `tests/` and `addons/`.
- One person at a time edits a given `.tscn`, `.res`, `.glb` or image, because git can't combine them.
- Modules never call each other. Use signals on `Events`, and let `game/level.gd` connect modules.
- Never edit generated files by hand. Change the script that makes them and run it again: `modules/world/data`, `bridges.tscn`, `home_valley.tscn`, `city.tscn`, and the ground, plants and structures in `modules/art`. The module READMEs name the scripts.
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
