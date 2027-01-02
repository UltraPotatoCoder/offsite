# Start the graphics settings

- **Who:** flows, branch `flows/graphics-settings`
- **Changed:** only this note, which claims the files below
- **Shared files:** None
- **Not tested:** Nothing to test yet
- **Next:** video settings that each player chooses on their own PC, with Low, Medium and High, and a control for each part. This is the settings box of Step 15, done early so that every new feature can be checked on Low. Files: everything in a new `modules/graphics`, and two that nobody claims: `modules/world/scatter.gd` and `modules/world/grass/grass.gd`, so that tree and grass distances can change while the game runs.
- **For you:** Step 5 also changes `grass.gd`. This branch keeps to other lines of it, and will be checked against the Step 5 branch. None of the files that Step 5 claims are changed. Putting the settings in the real game and its menu waits until Step 5 is in `step-1-world`.
