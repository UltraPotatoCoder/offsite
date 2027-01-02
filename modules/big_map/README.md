# big_map

Builds the island, a map of 32 x 32 km. It has no name yet. **The game does not use it yet.** The ground is shown by `modules/ground_stream` and the plants by `modules/foliage`, which are experiments too.

| File in `build/` | What it is |
| --- | --- |
| `painting.json` | What the map painter saved: land and sea, biomes, rough heights and how dangerous each place is, in squares of 32 m, and extra bridges. Painted by Rodrigo, who may still change it. |
| `layout.gd` | Where the players start, rivers, towns, landmarks, roads and places shaped by hand. A first suggestion, around the three cities of the painting. |
| `tracks.gd` | The two dirt bike tracks, with every jump. |
| `build_map.gd` | Makes the map out of those two. |
| `painting.comp`, `terrain.comp`, `erosion.comp` | The steps that run on the graphics card. |
| `road_router.gd` | Finds the way for each road. |
| `town_planner.gd` | Lays out streets, buildings, lamp posts and wrecks in the cities and villages. How many of each, and where, is at the top. |
| `build_bridges.gd` | Makes the bridges. Run it after the map. |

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

Then build the bridges, which takes about 10 seconds:

```
godot --headless --path . --script res://modules/big_map/build/build_bridges.gd
```

Without `--draft` or `--only` it builds everything into `data/`. Git leaves that folder out, because it is about 460 MB. `--only=0,0,15,15` also makes every square, without the finest erosion, and takes about 4 minutes on a PC without a graphics card.

## Look at it and ride on it

Build it first, then press F6 in one of these. They load the ground and the plants around the camera.

- `test/ride_island.tscn`: you stand on the start beach next to the bike, with the keys of the game.
- `test/fly_island.tscn`: a camera that flies.

In both, key 0 goes to the start, 1 to 3 to the cities, 4 and 5 to the dirt bike tracks, and 6 to 9 to villages. The top of `fly_island.gd` says how to save a picture from any place.

`ride_island.tscn` also rides by itself and reports crashes, holes and jumps:

```
godot --path . res://modules/big_map/test/ride_island.tscn -- "--ride=The Snakepit" --laps=2
```

`island.gd` holds all of it together. It answers the same questions as `World`, and `danger_at` says how dangerous a place is, for loot, animals and enemies. Nothing uses that yet.

## How it works

1. `painting.comp` softens the painting, and measures how far away the coast is.
2. `terrain.comp` gives each biome its own ground. The painted height says how high that is. Where nothing was painted, the biome decides.
3. Rivers find their level, and cut their valleys.
4. Erosion raises the high hills and mountains, and cuts small valleys into them.
5. Cities, villages and dirt bike tracks get even ground, and roads find a way around steep ground. A road that meets an earlier one follows it. Paved roads cross rivers and the sea on bridges. A bridge that was drawn in the painter goes straight from bank to bank, also over a canyon, and gets roads to the nearest ones on both sides. The tracks are laid last, with their jumps and banked corners.
6. The three cities get streets, and every street and village road gets buildings beside it, on even ground. `map_towns.gd` holds where everything stands, and `town_stream.gd` puts it there around the camera.
7. Textures, colours, trees and rocks. These rules are the same as in `modules/world/build/terrain.comp`.

Squares with only open sea are left out: 132 of 256 have land.

## What does not work yet

- There is no grass yet.
- The towns use the buildings that the game already has. The models of `flows/building-kit` take their place by themselves where they are in `modules/places`: until then a shop stands where a supermarket or workshop will be.
- Nobody has measured how fast the cities run.
- Nothing places the landmarks.
- `data/` has to go to other PCs in some way before the game can use this map.
