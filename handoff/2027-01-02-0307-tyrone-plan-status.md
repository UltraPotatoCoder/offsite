# Bring the plan and the briefing up to date with the animals note

- **Who:** tyrone, branch `claude/plan-animals-status`
- **Changed:** `docs/plan.md` says that deer, rabbits and wolves are built but not connected, and that Steps 1 to 4 need a full test run with nothing failing. `docs/briefing.md` names the one test that fails.
- **Shared files:** `docs/plan.md` and `docs/briefing.md`, those three lines only
- **Not tested:** the test result comes from the note of Flows, and was not run again
- **Next:** Nothing
- **For you:** run `git fetch origin '+refs/heads/*:refs/remotes/origin/*'` before `handoff/read.sh` if your copy tracks only one branch, as cloud copies can. Otherwise it shows old notes without saying so.
