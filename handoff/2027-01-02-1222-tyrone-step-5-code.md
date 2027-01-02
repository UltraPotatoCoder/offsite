# Add food, water, the tent, dying and saving (Step 5)

- **Who:** tyrone, branch `claude/project-thread-st9v6g`
- **Changed:** all the code of Step 5, in the files the first Step 5 note claims. Also `modules/world/world.gd` (a comment), `modules/world/grass/grass.gd` (`keep_out` can be called again) and `tests/core_check.gd` (saves are folders now), which it did not claim.
- **Shared files:** `game/`, `modules/core` (new signals, item fields, two items, saves), `modules/ui`, `tests/core_check.gd`
- **Not tested:** nobody has played it. It loads without errors, and a script went through the rules without a picture. `tests/run_all.sh` was not run.
- **Next:** `README.md`, `docs/plan.md`, `docs/briefing.md`, the module READMEs, and fixes after Tyrone plays it. All claims stay.
- **For you:** wolf bites: call `hurt(amount)` on a `CapsulePlayer`, on the host. `is_dead` says whom to leave alone. `game/level.gd` is free once this branch is in `step-1-world`.
