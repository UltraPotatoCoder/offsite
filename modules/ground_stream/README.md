# ground_stream

An experiment: ground for a world of 32 x 32 km or more, with only the squares around the player loaded. **The game does not use it.** It is here so that the work is not lost, and the real version can start from it.

| File | What it does |
| --- | --- |
| `ground_stream.gd` | Loads and drops squares of 2048 m around the camera, for any world size. |
| `stream_world.gd`, `.tscn` | Today's `World` on that ground, 32.8 x 32.8 km, with plants, grass, water, bridges and tracks. Needs the patch. |
| `test/` | The test scenes, and `existing_files.patch`. |
| `probe/` | Small scripts that answered one question each, such as what each way to swap a square costs. |
| `results/` | Where the tests write. Git leaves it out. |

## Before the first test

1. Make the plant files, about 9 MB. They are not in git:

   ```
   godot --headless --path . --script res://modules/foliage/build/split_scatter.gd
   ```

2. For the bike and co-op tests, apply the changes to existing files. They are a patch because Step 5 is changing the same files:

   ```
   git apply modules/ground_stream/test/existing_files.patch
   ```

   The patch fits `step-1-world` as it was on 2 January 2027 (a01f734). It does not fit the Step 5 branch any more, so after Step 5 these changes have to be made again by hand.

   `git apply -R` with the same file takes them out again. **Do not commit them.** Without the patch the game and these new modules load normally, but `stream_world.gd` and the scenes that use it do not work.

## Tests

Arguments go after `--`. Each list is at the top of its script.

| Scene in `test/` | Patch | What it does |
| --- | --- | --- |
| `bigmap_test.tscn` | no | Fly around: WASD, mouse, Space, Ctrl, Shift. With `--fly=stream` it flies by itself and measures each frame. |
| `look_check.tscn` | no | Compares pictures: before and after moving back, against the game's map, and for window sizes. |
| `ride_test.tscn` | yes | Rides or walks a road by itself, and measures bumps, frame times and shaking. Headless with `--fixed-fps 60` takes seconds. |
| `shake_picture.tscn` | yes | Measures shaking in the real picture, at four distances from the middle. |
| `ground_check.tscn` | yes | Compares the solid ground with `ground_height`. |
| `coop_far.tscn` | yes | Two players. Start it twice, one of them with `--host`. Add `--trick` to both for the centre trick, and `--quick` for only the last part. It listens on this PC only, on a port of its own. |

For example, a ride near the far corner with the centre trick:

```
godot --path . res://modules/ground_stream/test/ride_test.tscn -- --road=1 --from=17000 --to=18800 --move=5,9 --trick --view=3
```

## How it works

- **A square has an address** in the world, for example 24, 28, which never changes.
- **Own texture arrays.** `Terrain3DData.update_maps()` takes 300 ms or more with this many squares, so it is never called. This node writes each square into its own arrays and hands those to Terrain3D's shader.
- **Terrain3D still does** the drawing, the heights and the solid ground. For the last two it gets the nine squares around the camera.
- **The centre trick** (`moves_back`): each PC keeps its scene near its own player, because positions far from 0, 0, 0 are less exact and close things shake. Two squares away, everything moves back at once: `moved_back` here, and `Events.world_moved` for the rest of the game. `WorldOrigin` in `modules/core` turns a position in the scene into a place in the world and back. Everything sent to another PC has to be a place in the world.
- **Far heights.** `height_anywhere` reads the file of a square that is not loaded. Starting places, jumps and parked bikes need that.
- **The shader is changed a little** while loading, so the ground textures do not jump. If an update of Terrain3D changes those lines, there is an error in the log.

## Results

On a GTX 1060 6 GB at 1920 x 1080, with V-Sync off, on 2 January 2027. The world is today's map laid out again and again.

| | New ground | Today's game |
| --- | --- | --- |
| Flying at 30 m/s over 5 squares, average and slowest frame, without grass, water, bridges and tracks | 18.1 and 28.8 ms | 18.4 and 28.8 ms (19.0 and 34.0 with them) |
| The same in a world of 100 x 100 km, with moving back | 16.0 and 28.6 ms | |
| Riding at the far corner, third person | 26.3 and 36.1 ms | 25.3 and 35.0 ms |
| The same in first person, with the centre trick | 24.1 and 31.2 ms | 23.6 and 33.4 ms |
| Video memory on that ride | 1503 MB | 1699 MB |
| Falling through, or an extra bump at a border | none | |

| Shaking, in pixels | Hands, looking down | Dashboard | Third person |
| --- | --- | --- | --- |
| 15.5 km out | 2.07 | 0.87 | 0.20 |
| 7.9 km out, today's corners | 1.45 | 0.42 | 0.11 |
| 4.1 km out, about the furthest with the centre trick | 0.76 | 0.23 | 0.05 |

Co-op with two copies on one PC passed with and without the centre trick: 38 km apart, meeting, riding side by side, a parked bike, a crate and dropped items. Everything stood in the same place on both, to about 1 mm.

## What does not work yet

- With the centre trick, tyre tracks and dust that are already there do not move along.
- Rivers, bridges and buildings are all loaded at once.
- The map screen still shows 16 km.
- `height_anywhere` can stop the game for about 40 ms the first time.
- Not tested: two real PCs, more than two players, joining late while far away, crashes and swimming far out, other graphics cards.

## What the real version has to change

- In the patch: `game/level.gd`, `modules/core/events.gd`, `modules/inventory/inventories.gd`, `modules/motorcycle/motorcycle.gd`, `modules/world/world.gd`, `modules/world/grass/grass.gd`, and in `modules/player` `capsule_player.gd`, `capsule_player.tscn`, `player_camera.gd` and `survivor.gd`.
- Not yet: `game/level.tscn`, `modules/world/world.tscn`, `modules/world/water.gd`, `modules/world/trails/`, `modules/ui/map/map_screen.gd` and `tests/map_check.gd`.

## Things to know

- Set `region_size` after the Terrain3D node is in the tree. Before that it is ignored.
- `ResourceLoader` with `CACHE_MODE_IGNORE` can read a file only once on a worker thread in Godot 4.8.
- Nothing here saves or deletes a region file.
