# places

Landmarks and loot spots.

Part of: World side.

Test scene: `test/places_test.tscn`. It shows the places without the ground.

| Folder or file | What is in it |
| --- | --- |
| `house.tscn`, `barn.tscn`, `fuel_station.tscn` | Buildings with everything in them. Change them by hand in the editor. |
| `containers/` | Things to search: crate, shelf, car, fuel pump and so on. |
| `loot/` | What can be found, one list for each type of place. |
| `home_valley.tscn`, `city.tscn` | Everything on its place on the map. Made by `build/build_places.gd`, so change that script and run it again. It works with `--headless`. |

The first five places are near the start: the fuel station, the water tower next to it, a house across the highway, a farm beside Ford Track, and a lorry that left the highway west of the river. Every wrecked car, van and bus can be searched too, also in the city.

## Change what you find

Open a list in `loot`. `fewest` and `most` say how many finds there are in one box. Each find has an item, how often it turns up next to the others, and how many you get at most.

## Add something to search

1. Put a scene from `containers` in a building, or in `_first_places` in `build_places.gd`.
2. To give it another list than usual, set `loot`.

For a new kind, duplicate a scene in `containers`, and add a file with its name and number of slots to `modules/inventory/bags`. `game/level.gd` finds everything to search by itself and gives it to the [inventory](../inventory) module, which decides what is inside when somebody opens it.

Put a `BareGround` under a floor, so that no grass comes up through it. There is room for 16 on the map.
