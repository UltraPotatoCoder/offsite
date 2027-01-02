# Join OffSite

This is everything you need to start building the game on your own PC, with your own Claude Code. Setting up takes a few minutes, plus a download of about 400 MB.

## Set up once

1. Install **Godot 4.8**, the standard version and not .NET. Everyone uses the same version, because another one can rewrite project files when it saves.
2. Install **Git**, with **Git LFS** for the models and textures. GitHub's "Download ZIP" leaves those out, so don't use it.
3. Get the game:

   ```
   git lfs install
   git clone https://github.com/UltraPotatoCoder/offsite.git
   cd offsite
   ```

4. In Godot, choose **Import** and pick `project.godot`. The first start is slow. Then press **F5** to play. The keys are in the [README](../README.md#play-it).
5. Open Claude Code in the `offsite` folder and write:

   > Read CLAUDE.md, docs/briefing.md and docs/plan.md. Then ask me who I am and which modules I own, and tell me what I can work on.

That's all. The rules are in [CLAUDE.md](../CLAUDE.md), which your Claude reads by itself every time. What is built is in the [briefing](briefing.md), and what is planned is in the [plan](plan.md). They all come along with every `git pull`, so you always have the newest version.

## How the two of you stay in sync

Every commit comes with a short [handoff note](../handoff). It says what changed, what isn't tested, and which files come next. Each Claude reads the other's notes before it starts and before every commit. If a note claims a file you need, your Claude stops and asks you, and you agree with Tyrone who goes first.

## What only you can do

- **Agree with Tyrone** who takes which side of the game and which step. The [progress table](plan.md#progress) shows who has what.
- **Save and close Godot** when your Claude wants to pull, merge or switch branches.
- **Play your change** with F5 before you ask for a pull request.
- **Look at Tyrone's pull requests**, and Tyrone looks at yours.
- **Tell Tyrone when something feels broken** before you fix it, in case it's already being worked on.
- **Don't update Godot or an add-on** on your own. Do it together.

## One piece of work, from start to finish

Your Claude can do all of this. It's here so you know what happens, or for when you work without it.

```
# 1. Start from the newest game, with Godot closed, and read the notes
git switch step-1-world
git pull
bash handoff/read.sh
git switch -c yourname/campfire
# write a note in handoff/ that claims the files you will change
git add handoff
git commit -m "Start the campfire"
git push -u origin yourname/campfire

# 2. Work, play with F5, then look at what changed
git status
git diff
bash handoff/read.sh
# write a new note in handoff/ for this commit
git add modules/crafting handoff
git commit -m "Add a campfire"
git push

# 3. Bring in what the other person finished, with Godot closed, and play again
git fetch origin
git merge origin/step-1-world
git push

# 4. Open a pull request into step-1-world on GitHub
```

On Windows, run `bash` commands in Git Bash, which comes with Git.

## If you get a conflict anyway

Nothing is lost: `git merge --abort` takes you back to before the merge. Your Claude can solve conflicts in code and text. For a scene, model or picture it asks you, because git can't combine those. Agree with Tyrone which version stays, and redo the other change on top of it.
