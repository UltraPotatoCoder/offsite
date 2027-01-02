class_name FoliageSquare
extends Resource
## Every plant and rock on one square of 2048 m, 8 bytes each and sorted by tile. Places are
## measured from the corner of the square, so it can be shown anywhere.

const SIZE := 2048.0
const TILE := 128.0
const TILES := 16 # along one side of the square
const BYTES := 8
const LOWEST := -50.0
const HEIGHT_STEP := 0.025
const SIZE_STEP := 3.0 / 256.0

## The names of the kinds in this square. Items give the place in this list.
@export var kinds := PackedStringArray()
## Number of the first item of each tile, row by row, with the total at the end.
@export var starts := PackedInt32Array()
## Per item: x and z in the tile as 16 bits each, height as 16 bits, kind, size as 8 bits.
@export var items := PackedByteArray()
