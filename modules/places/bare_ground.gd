class_name BareGround
extends Node3D
## No grass grows in this box, so that none comes up through a floor. It starts at this node
## and turns with it. The level passes it on to World.

const GROUP := &"bare_ground"

## Width along x and depth along z, in metres.
@export var size := Vector2(4.0, 4.0)


func _ready() -> void:
	add_to_group(GROUP)
