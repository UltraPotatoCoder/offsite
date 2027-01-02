# Add start lines, lap times and scoreboards for dirt bike tracks

- **Who:** flows, branch `flows/track-times`, on top of `flows/island-map` and `flows/building-kit`
- **Changed:** new module `modules/races`: a gate, a chequered line, a lap clock with checkpoints, and a board with the best time of up to four riders. New parts in `modules/places/kit/parts/race.gd`, with the blueprints and models `race_gate` and `race_board`. No existing file changed.
- **Shared files:** None
- **Not tested:** nobody has ridden it. Checked by itself: a lap with 1, 3 and 4 copies on one PC, one joining late, laps on both real tracks, and saving together with the Step 5 branch. The frame rate was not measured.
- **Next:** connecting it in the game, once the island and Step 5 are in `step-1-world`
- **For you:** to try it, open `modules/races/test/race_test.tscn` and press F6. Once you add player names, `_name_of` in `race_tracks.gd` can use them.
