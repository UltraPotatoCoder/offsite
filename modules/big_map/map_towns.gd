class_name MapTowns
extends Resource
## What stands in the cities and villages. build/town_planner.gd makes it, and the heights are
## those of the ground.

## Buildings: { "what": String, "at": Vector3, "turn": float in radians, "size": Vector2,
## "town": String }. The front, +z, looks at the street.
@export var plots: Array[Dictionary] = []
## Lamp posts and wrecks: { "what": String, "at": Vector3, "turn": float }.
@export var things: Array[Dictionary] = []
