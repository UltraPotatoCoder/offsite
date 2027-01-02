# A test scene that flies over the island

- **Who:** flows, branch `flows/island-map`
- **Changed:** `modules/big_map/test/fly_island.tscn` loads the island around the camera, after building it. `build_map.gd` can build a part of the island with `--only`. `modules/ground_stream/ground_stream.gd` leaves out squares without a file, which are open sea.
- **Shared files:** None
- **Not tested:** on a graphics card. Without a window the squares load as they should. Nobody has ridden on the island.
- **Next:** try it on Rodrigo's PC, then Rodrigo's painting
- **For you:** Nothing
