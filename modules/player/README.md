# player

Movement, camera, health, food and water.

Part of: Player side.

Test scene: `test/player_test.tscn` (F6), with walls to climb, a low tunnel, a corridor for the camera, towers to fall from, a pool, a door and a bike.

## Controls

| Key | On foot |
| --- | --- |
| W, A, S, D | Walk, or swim in deep water |
| Shift | Run or swim faster, forwards only |
| Ctrl | Crouch while held. You stay down while something is right above you |
| Space | Jump. In front of a wall of 0.45 to 1.7 m, or at the edge of the water, climb up |
| E | Use what the text on the screen says |
| F | Open the bags of the bike next to you |
| G | Fly, only for testing |
| V | Three camera distances, then first person |

## How it works

- `capsule_player.tscn` is the player. The capsule is only what bumps into things.
- What the player does on foot is `stance`: standing, crouching, swimming or climbing. It is sent to the other players, and each PC works out the pose from it. All speeds and heights are constants at the top of `capsule_player.gd`.
- For water, set `CapsulePlayer.water_height` to a function that takes a position and returns the height of the surface, as `game/level.gd` does.
- `interactor.gd` finds what E and F would use. To make something usable, see `Interactable` in the [core](../core) module.
- `survivor.gd` poses the visible body: walking, crouching, swimming, climbing, jumping, riding, standing up on the bike and falling as a ragdoll. The model is built by `models/build_survivor.py`.
- Every piece of clothing is its own node, so gear can replace one piece at a time: head (`Head`, `Hair`, `Helmet`), torso (`Hips`, `Chest`, `UpperArm*`, `LowerArm*`), hands (`Hand*`), legs (`Thigh*`, `Shin*`), feet (`Foot*`), and the `Backpack`.
- `player_camera.gd` is the view, third person by default. V steps through three distances and then first person, on foot and on the bike.
- `falls.gd` works out all fall damage in one function, `Falls.damage(impact, protection)`. Gear only has to set `protection` on the player, from 0 to 1.

Falls take at most 35 of 100 health and never kill, until dying arrives in Step 5. Health comes back slowly.
