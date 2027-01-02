class_name SenseTarget
extends RefCounted
## Somebody who can be seen and heard: a player, an animal, and later a gang member.

## What it is, such as &"player" or &"wolf".
var kind: StringName
## Tells two of the same kind apart. For a player it is the peer id.
var id := 0
## Where its feet are.
var place := Vector3.ZERO
## From how many metres away it can be heard.
var noise := 0.0


func _init(of_kind: StringName, with_id: int, at: Vector3, heard_from := 0.0) -> void:
	kind = of_kind
	id = with_id
	place = at
	noise = heard_from
