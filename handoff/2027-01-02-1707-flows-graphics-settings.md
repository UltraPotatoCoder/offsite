# Add video settings that each player chooses

- **Who:** flows, branch `flows/graphics-settings`
- **Changed:** `modules/graphics` is new: presets Low, Medium and High, and 11 single settings plus field of view, with a screen and saving. F6 in `test/graphics_map.tscn` plays the real game with them. In `modules/world`, `scatter.gd` and `grass/grass.gd` have a new `set_reach`. F5 is the same as before.
- **Shared files:** None
- **Not tested:** nobody has played it, and no frame rate was measured. Ground detail and grass distance have not been seen in a picture. Its own check passes. `tests/run_all.sh` has only the old bike failure on the hills.
- **Next:** fixes after Flows plays it, in the same files. Then the lines in `game/` and a button in the pause menu, once Step 5 is in `step-1-world`.
- **For you:** nothing now. This merges with the Step 5 branch without conflicts. New things that cost the graphics card a lot should follow a setting: see "Add a setting" in the module's README.
