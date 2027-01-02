# How dangerous each place on the island is

- **Who:** flows, branch `flows/island-map`
- **Changed:** only `modules/big_map`. The painter has a fourth layer for danger, from 1 (calm) to 4 (deadly, with the best finds), with a first suggestion in it. `Island.danger_at(place)` tells it. The bike that rides by itself no longer runs out of fuel.
- **Shared files:** None
- **Not tested:** only that the numbers come out right. Nothing uses them yet.
- **Next:** how fast the cities run on Rodrigo's PC
- **For you:** loot, animals and gangs could ask `danger_at` once the island is in the game. A full tank lasts about 17 km at full speed, and the island is about 30 km from end to end.
