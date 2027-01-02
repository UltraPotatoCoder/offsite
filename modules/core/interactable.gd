class_name Interactable
extends Area3D
## Something the player can use with a key, normally E: a bike, a door, loot, a trader.
## Add it to a scene with a CollisionShape3D that covers where you can use it from, and
## connect [signal used]. The player module finds it and shows "E  Text" by itself.

## Somebody on this PC pressed the key. When others have to see what happens, ask the host
## with an RPC from here, as motorcycle.gd does.
signal used(peer_id: int)

## Physics layer 4, "interactable".
const LAYER := 8

@export var text := "Use"
## The input action that uses it: "interact" is E, and "bike_bags" is F.
@export var action: StringName = &"interact"
## Where the text floats, seen from this node.
@export var prompt_position := Vector3(0.0, 1.0, 0.0)
## Turn it off while it can't be used, such as a bike that somebody rides.
@export var enabled := true
## For something large that other things can be in, such as a river. They all go before it.
@export var goes_last := false


func _init() -> void:
	collision_layer = LAYER
	collision_mask = 0
	monitoring = false


func prompt_place() -> Vector3:
	return to_global(prompt_position)
