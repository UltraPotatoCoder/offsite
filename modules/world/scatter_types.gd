class_name ScatterTypes
## The trees, bushes and rocks that fill the map. The number of each is its place in the
## list, and has to match the constants in build/terrain.comp.
##
## "model" is the function in build_plants.gd that makes it. "picture" is the width in
## metres of its picture for far away, which only those with "far" show. "post" is the
## radius and height of the trunk you bump into, and "rock" half the size of a rock.

const LIST: Array[Dictionary] = [
	{},
	{ "name": "oak", "model": "oak", "picture": 11.0, "far": true, "post": Vector2(0.4, 5.0) },
	{ "name": "birch", "model": "birch", "picture": 11.8, "far": true, "post": Vector2(0.22, 6.0) },
	{ "name": "pine", "model": "pine", "picture": 14.6, "far": true, "post": Vector2(0.32, 8.0) },
	{ "name": "snow_pine", "model": "pine", "look": "snowy", "picture": 14.6, "far": true, "post": Vector2(0.32, 8.0) },
	{ "name": "dead_tree", "model": "dead_tree", "picture": 9.5, "far": true, "post": Vector2(0.32, 5.0) },
	{ "name": "willow", "model": "willow", "picture": 9.8, "far": true, "post": Vector2(0.48, 4.0) },
	{ "name": "palm", "model": "palm", "picture": 10.5, "far": true, "post": Vector2(0.32, 6.0) },
	{ "name": "cactus", "model": "cactus", "picture": 5.0, "far": true, "post": Vector2(0.42, 4.4) },
	{ "name": "bush", "model": "bush", "picture": 2.6 },
	{ "name": "dry_bush", "model": "dry_bush", "picture": 1.8 },
	{ "name": "reeds", "model": "reeds", "picture": 2.2 },
	{ "name": "boulder", "model": "boulder", "picture": 3.4, "far": true, "rock": Vector3(0.95, 0.75, 0.85) },
	{ "name": "slab", "model": "slab", "picture": 5.0, "rock": Vector3(1.7, 0.35, 1.2) },
	{ "name": "red_boulder", "model": "red_boulder", "picture": 3.6, "far": true, "rock": Vector3(1.0, 1.0, 0.9) },
	{ "name": "snow_boulder", "model": "boulder", "look": "snowy", "picture": 3.4, "far": true, "rock": Vector3(0.95, 0.75, 0.85) },
	{ "name": "fern", "model": "fern", "picture": 2.4 },
]
