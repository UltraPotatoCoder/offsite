@tool
class_name BuildingPalette
extends Resource
## The colours of one building. Change one here and every part that uses it follows.

@export var wall := Color("c0b498")
## The band along the bottom of the walls.
@export var wall_low := Color("93876c")
## Inside walls.
@export var inside := Color("b5afa0")
## Frames, edges and the tops of walls.
@export var trim := Color("b3ad9d")
## What should be seen first: canopy edges, doors, awnings.
@export var accent := Color("e2452e")
## The colour that goes with it, for doors, seats and stripes.
@export var second := Color("62c4a0")
@export var roof := Color("7b7a72")
@export var floor := Color("a39c8b")
@export var sign_board := Color("e2452e")
@export var sign_text := Color("f1e9d8")
