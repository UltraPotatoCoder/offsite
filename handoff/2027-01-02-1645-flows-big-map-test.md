# Save an experiment for a 32 x 32 km map

- **Who:** flows, branch `flows/big-map-test`
- **Changed:** new `modules/ground_stream` and `modules/foliage`: only the ground and plants around the player are loaded. Also `modules/core/world_origin.gd`. Flows wants a 32 x 32 km map in the shape of the UK. The game itself does not change.
- **Shared files:** `modules/core`, one new file
- **Not tested:** two real PCs, more than two players. Results are in `modules/ground_stream/README.md`.
- **Next:** Nothing. No files are claimed. The real version waits until Step 5 is in `step-1-world`.
- **For you:** nothing to do now. The real version will need these files that Step 5 claims: `game/level.gd`, `game/level.tscn`, `modules/core/events.gd`, `modules/inventory/inventories.gd`, `modules/motorcycle/motorcycle.gd`, `modules/ui/map/map_screen.gd`, and `capsule_player.gd`, `capsule_player.tscn`, `player_camera.gd`, `survivor.gd` in `modules/player`. Also files in `modules/world`. The test edits are only a patch in `modules/ground_stream/test`.
