# races

Start lines and scoreboards for the dirt bike tracks. Each track gets a gate, a chequered line and a board with the best time of the four fastest riders, one time each.

Part of: World side. **The game does not use it yet**, because the island with the tracks is not in the game.

Test scenes (F6):

| Scene | What it is |
| --- | --- |
| `test/race_test.tscn` | A small practice loop with two jumps. B adds a made-up rider to the board, N clears it. |
| `test/ride_tracks.tscn` | The real tracks on the island, on keys 4 and 5. Build the island first, see `modules/big_map`. |
| `test/race_check.tscn` | An automatic check, also with several players. How to run it is at the top of its script. |

## How a lap works

- Riding over the line in the right direction starts the clock, and the next time it ends the lap and starts a new one.
- Every 40 m there is an invisible checkpoint across the track. Miss one and the lap does not count, so there are no shortcuts.
- After a fall the clock goes on. Get back on within a minute, or the lap stops.
- Riding back over the line, or far away from the track, also stops it.

## Use it in a level

Add `race_tracks.tscn` to the level, and do this on every PC before anybody joins:

```gdscript
$RaceTracks.ground_height = _island.ground_height
$RaceTracks.add_tracks_of(paths.roads) # a MapPaths
```

It finds the tracks itself: they are the roads that lean in corners. For any other loop there is `add_track`.

## Co-op and saving

Your PC times your own laps, because it also moves your bike. The host keeps the times, drops impossible ones, and sends the boards to everyone, also to players who join later.

The times are in a `races` section of `SaveGame`, so they are saved with the world as soon as Step 5 is in the game. Riders are then known by `SaveGame.my_id()`. Until then the times are gone when the host stops.

Each PC sends its player's name with a lap: the one they typed by pressing E at any board, which their PC remembers, or else the name of their Windows account. Step 16 can use the Steam name instead of the account. Somebody without a usable name is RIDER 1, RIDER 2 and so on.

## The models

The gate and the board are made of parts from `modules/places/kit`: blueprints `race_gate` and `race_board`, drawn in `parts/race.gd`. The sizes at the top of `time_board.gd` belong to `race_board`.
