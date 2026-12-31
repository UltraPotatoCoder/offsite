class_name MapPaths
extends Resource
## Every river and road on the map. Written by build/build_map.gd.

## Each river is { "name": String, "dry": bool, "points": PackedVector3Array,
## "widths": PackedFloat32Array }. Heights are the water surface, widths middle to bank.
@export var rivers: Array[Dictionary] = []
## Each road is { "name": String, "paved": bool, "points": PackedVector3Array,
## "width": float, "bridge": PackedByteArray }. Heights are the road surface, and
## "bridge" is 1 at every point that hangs in the air.
@export var roads: Array[Dictionary] = []
