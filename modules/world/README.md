# world

Terrain, rivers, roads and loading the map in pieces.

Part of: World side.

Test scene: `test/world_test.tscn`. Fly with WASD, the mouse, Space, Ctrl and Shift.

The map is 16 x 16 km, with its middle at 0, 0 and the sea at height 0. North is -Z.

| File | What it does |
| --- | --- |
| `world.gd` | What other parts of the game use: `ground_height(place)`, `water_height(place)`, `ground_kind(place)`, `set_solid_around(body)`, `keep_grass_out(floors)` and `is_settled()`. |
| `scatter.gd` | Shows trees, bushes and rocks in pieces around the camera, and makes the close ones solid. |
| `grass/` | Grass and flowers up to about 200 m from the camera, placed by the graphics card. |
| `water.gd` | Rivers and the sea. |
| `trails/` | Dust behind the wheels and the marks they leave. `GROUNDS` in `trails.gd` sets the look for each kind of ground. The newest puff or mark replaces the oldest, so the cost has a limit. |
| `bridges.tscn` | Every bridge. |
| `data/` | The finished map. Made by the scripts below, so do not edit it by hand. |

## Change the map

`build/layout.gd` holds the plan: where the biomes, rivers, roads, hills and city are. `build/terrain.comp` holds the shape and colours of the land. After changing either, close the game and run these in order. They need a graphics card and take under a minute together:

```
godot --path . --script res://modules/world/build/build_map.gd
godot --path . --script res://modules/world/build/build_bridges.gd
godot --path . --script res://modules/places/build/build_places.gd
```

Then run `tests/map_check.tscn`. Paved roads climb at most 13%, and dirt tracks 20%, except right beside a bridge.

In `world.tscn`, keep `vertex_spacing` as the first property of the Terrain and `data_directory` as the last. Terrain3D 1.1.0 crashes while loading in any other order.
