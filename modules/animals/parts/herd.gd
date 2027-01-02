class_name Herd
extends RefCounted
## A group that stays together and warns each other.

## Somebody noticed danger.
signal alarmed(threat: SenseTarget)
## Somebody found prey.
signal called(prey: SenseTarget)

## They wander around this place.
var home := Vector3.ZERO
var members: Array[Node3D] = []


func add(member: Node3D) -> void:
	members.append(member)
	member.tree_exiting.connect(func() -> void: members.erase(member))


## The way to go to keep this many metres from the others, or zero when there is room.
func push_apart(member: Node3D, room: float) -> Vector3:
	var push := Vector3.ZERO
	for other in members:
		var away := member.global_position - other.global_position
		away.y = 0.0
		var distance := away.length()
		if other != member and distance < room and distance > 0.01:
			push += away / distance * (1.0 - distance / room)
	return push
