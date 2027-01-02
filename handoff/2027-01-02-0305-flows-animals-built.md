# Add deer, rabbits and wolves

- **Who:** flows, branch `flows/animals`
- **Changed:** `modules/animals`: the three animals, a test scene (F6), a check, and the reusable pieces in `parts`. They are not in the game yet.
- **Shared files:** None
- **Not tested:** nobody has played it by hand. The code in its README for `level.gd` was not run as written. Tried on the real map with a similar connection, and with two connected games on one PC.
- **Next:** connecting it to the game, once Step 5 has released `game/` and `modules/player`
- **For you:** could Step 5 give the player a way to be hurt by something else, called from the host with a peer id and an amount? Wolf bites need it. `modules/animals/README.md` has the lines for `level.gd`. In `tests/run_all.sh`, "nobody falls off on the hills" in the bike check already failed before this branch. Everything else passed.
