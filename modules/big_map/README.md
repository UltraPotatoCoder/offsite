# big_map

Builds the island, a map of 32 x 32 km. It has no name yet. **The game does not use it yet.** The ground is shown by `modules/ground_stream` and the plants by `modules/foliage`, which are experiments too.

| File in `build/` | What it is |
| --- | --- |
| `painting.json` | What the map painter saved: land and sea, biomes and rough heights, in squares of 32 m. **For now a stand-in**, not Rodrigo's painting. |
| `layout.gd` | Rivers, towns, landmarks, roads and places shaped by hand. A first suggestion. |
| `build_map.gd` | Makes the map out of those two. |
| `painting.comp`, `terrain.comp`, `erosion.comp` | The steps that run on the graphics card. |
| `road_router.gd` | Finds the way for each road. |

## Build it

It needs a graphics card. A quick look, which saves nothing, takes about a minute even without one:

```
godot --path . --script res://modules/big_map/build/build_map.gd -- --draft --preview=map.png
```

| Argument | What it does |
| --- | --- |
| `--draft` | Every 16 m, without the finest erosion, and saves nothing |
| `--preview=<file.png>` | A picture from above |
| `--only=9,5` | A quick draft, and then one square of 2048 m in full detail, which is saved. `--only=7,4,10,7` does all squares from the first to the second. |
| `--dump=<folder>` | Heights and paths as plain files, for other tools |
| `--painting=<file.json>` | Uses another painting |

Without `--draft` or `--only` it builds everything into `data/`. Git leaves that folder out, because it is about 460 MB. `--only=0,0,15,15` also makes every square, without the finest erosion, and takes about 4 minutes on a PC without a graphics card.

## Look at it

Build it, and then run `test/fly_island.tscn` with F6. It loads the ground and the plants around the camera. Keys 1 to 9 jump to a town. The top of `fly_island.gd` says how to save a picture from any place.

## How it works

1. `painting.comp` softens the painting, and measures how far away the coast is.
2. `terrain.comp` gives each biome its own ground. The painted height says how high that is. Where nothing was painted, the biome decides.
3. Rivers find their level, and cut their valleys.
4. Erosion raises the high hills and mountains, and cuts small valleys into them.
5. Towns get even ground, and roads find a way around steep ground. A road that meets an earlier one follows it. Paved roads cross rivers and the sea on bridges.
6. Textures, colours, trees and rocks. These rules are the same as in `modules/world/build/terrain.comp`.

Squares with only open sea are left out: 132 of 256 have land.

## What does not work yet

- The build with the finest erosion was never run, only the one with `--only=0,0,15,15`. Nobody has ridden on it.
- `fly_island.tscn` was not seen on a graphics card yet. Without one, the terrain add-on crashes.
- There is no grass yet, and bridges are not built, so paved roads stop at the water.
- There are no buildings in the towns. Streets are only painted on the ground.
- Nothing places the landmarks.
- `data/` has to go to other PCs in some way before the game can use this map.
