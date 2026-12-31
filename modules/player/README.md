# player

Movement, camera, health, food and water.

Part of: Player side.

Try it in `modules/motorcycle/test/bike_test.tscn` (F6). Step 2 adds the rest of the movement: crouching, climbing and swimming.

- `capsule_player.tscn` is the player. The capsule is only what bumps into things.
- `survivor.gd` poses the visible body: walking, jumping, riding, standing up on the bike and falling as a ragdoll. The model is built by `models/build_survivor.py`.
- Every piece of clothing is its own node, so gear can replace one piece at a time: head (`Head`, `Hair`, `Helmet`), torso (`Hips`, `Chest`, `UpperArm*`, `LowerArm*`), hands (`Hand*`), legs (`Thigh*`, `Shin*`), feet (`Foot*`), and the `Backpack`.
- `player_camera.gd` is the view, third person by default. V steps through three distances and then first person, on foot and on the bike.
- `falls.gd` works out all fall damage in one function, `Falls.damage(impact, protection)`. Gear only has to set `protection` on the player, from 0 to 1.

Falls take at most 35 of 100 health and never kill, until dying arrives in Step 5. Health comes back slowly.
