# The island from Rodrigo's painting, with two dirt bike tracks

- **Who:** flows, branch `flows/island-map`
- **Changed:** only `modules/big_map`. It builds from Rodrigo's finished painting. Biomes change into each other over about 600 m, in patches. Cities are where they are painted, and all other towns are villages. Each desert has a dirt bike track with jumps (`build/tracks.gd`). `test/ride_island.tscn` is for riding on the island, and it can also ride a road or track by itself. `build/build_bridges.gd` makes bridges. Deep pits by the coast and ridges on canyon walls are fixed.
- **Shared files:** None
- **Not tested:** by a person. The bike rode both tracks by itself without a crash, on a PC without a graphics card. There the ground was sometimes not solid for half a second, also with the ground of Terrain3D alone. It was not seen on Rodrigo's PC.
- **Next:** build and ride it on Rodrigo's PC, and Rodrigo chooses more places for bridges
- **For you:** Nothing
