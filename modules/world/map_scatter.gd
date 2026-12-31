class_name MapScatter
extends Resource
## Every tree, bush and rock on the map, 8 bytes each and sorted by tile, so any part
## can be read without the rest. Written by build/build_map.gd.

const TILE := 128.0
const TILES := 128 # along one side of the map
const HALF_MAP := 8192.0
const BYTES := 8
const LOWEST := -50.0
const HEIGHT_STEP := 0.025

## Number of the first item of each tile, row by row, with the total at the end.
@export var starts := PackedInt32Array()
## Per item: x and z in the tile as 16 bits each, height as 16 bits, kind, size as 8 bits.
@export var items := PackedByteArray()
