class_name Senses
extends Node
## Eyes and ears. Looks the way its parent faces, which is along -Z.

@export var sight := 60.0 ## How far it sees, in metres.
@export_range(0.0, 360.0) var sight_angle := 240.0 ## How wide it sees, in degrees.
@export var hearing := 1.0 ## 2 hears everything from twice as far.
@export var eye_height := 1.0

var around: Surroundings


## The nearest one of these kinds that it sees or hears, or null.
func nearest(targets: Array[SenseTarget], kinds: Array[StringName]) -> SenseTarget:
	var found: SenseTarget = null
	var closest := INF
	var here := (get_parent() as Node3D).global_position
	for target in targets:
		var away := here.distance_to(target.place)
		if away < closest and target.kind in kinds and notices(target):
			found = target
			closest = away
	return found


func notices(target: SenseTarget) -> bool:
	var body := get_parent() as Node3D
	var away := target.place - body.global_position
	var distance := away.length()
	if distance <= target.noise * hearing:
		return true
	if distance > sight or distance < 0.01:
		return distance < 0.01
	if (-body.global_basis.z).angle_to(away) > deg_to_rad(sight_angle) / 2.0:
		return false
	var eyes := Vector3.UP * eye_height
	return around == null or around.can_see(body.global_position + eyes, target.place + Vector3.UP)
