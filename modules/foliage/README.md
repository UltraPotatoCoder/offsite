# foliage

An experiment: trees, bushes and rocks as a module of their own. It knows nothing about the ground or the world module. **The game does not use it.** It is shown together with the ground in `modules/ground_stream`.

| File | What it does |
| --- | --- |
| `foliage.gd` | Shows the plants around the camera and makes the near ones solid. Call `show_square`, `drop_square` and `move_by`. |
| `foliage_kind.gd` | What one kind of plant is made of: near model, simple model, far picture, solid shape and distances. |
| `kinds/` | One file for each kind. |
| `foliage_square.gd`, `squares/` | Where the plants are, one file for each square of 2048 m. The files are not in git, see below. |
| `build/split_scatter.gd` | Makes the kinds and the squares out of the world module's `scatter.res`. |
| `steady_range.gdshaderinc` | Keeps colours and distances the same when everything moves back to the middle. |

## Make the square files

They are about 9 MB together, and come out of `modules/world/data/scatter.res`. Make them once before using this module, and again when the plants on the map change:

```
godot --headless --path . --script res://modules/foliage/build/split_scatter.gd
```

It checks that no plant was lost. Kinds that are there already stay as they are.

## Use it

Add a `Foliage` node, and for each square that comes into view call `show_square(address, file, corner)`: the file is the column and row in `squares/`, and the corner is where the square starts in the scene. Call `drop_square(address)` when it goes, and `move_by(by)` when the whole world moves. `modules/ground_stream/stream_world.gd` shows how.

## Test

`test/kind_check.tscn` adds a new kind with one file, and checks that it is drawn, solid, and gone after dropping its square. Run it with a window: headless, nothing is drawn. To see everything, fly in `modules/ground_stream/test/bigmap_test.tscn`.

## What does not work yet

- Plants are solid within 170 m of this PC's own camera only. Animals that the host moves near a far player will not bump into trees.
- It draws what the game draws now. Fewer or simpler plants for slower PCs is not a setting yet.

## Add a kind of plant

Put one new `FoliageKind` file in `kinds/`. Its file name is its name. Nothing else has to change. To see it on the map, its name also has to be in the square files, because those say where things grow. A square with a name that has no file just leaves it out.

All plants of one kind in a tile are drawn as copies of one model, which the processor sends in one go. The graphics card still draws every leaf.
