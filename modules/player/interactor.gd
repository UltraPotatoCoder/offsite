class_name PlayerInteractor
extends Node3D
## Finds the Interactable that the player means, shows its text, and uses it with E.
## The player turns it on while on foot, only on their own PC.

## Nothing behind a wall can be used, unless the wall itself is the thing, such as a door.
const WALLS := 1
const CHEST := Vector3(0.0, 0.9, 0.0)
const EYES := Vector3(0.0, 1.3, 0.0)
## How much nearer something feels, in metres, when you look straight at it.
const LOOKING_AT := 1.5

var active := false:
	set(value):
		active = value
		_target = null
		_prompt.hide()
		set_physics_process(value)
		set_process_unhandled_input(value)

var _target: Interactable
var _body := SphereShape3D.new()

@onready var _prompt: Label3D = $Prompt


func _ready() -> void:
	_body.radius = 0.5
	_prompt.top_level = true
	active = false


func _physics_process(_delta: float) -> void:
	_target = _find()
	_prompt.visible = _target != null
	if _target != null:
		_prompt.text = "E  " + _target.text
		_prompt.global_position = _target.prompt_place()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if is_instance_valid(_target) and _target.enabled:
		get_viewport().set_input_as_handled()
		_target.used.emit(multiplayer.get_unique_id())


func _find() -> Interactable:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _body
	query.transform.origin = global_position + CHEST
	query.collision_mask = Interactable.LAYER
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var camera := get_viewport().get_camera_3d()
	var looking := -camera.global_basis.z if camera != null else -global_basis.z
	var best: Interactable = null
	var best_distance := INF
	for hit in get_world_3d().direct_space_state.intersect_shape(query, 16):
		var found := hit["collider"] as Interactable
		if found == null or not found.enabled:
			continue
		var way := found.prompt_place() - global_position - CHEST
		var distance := way.length() - LOOKING_AT * way.normalized().dot(looking)
		if distance < best_distance and _can_reach(found):
			best = found
			best_distance = distance
	return best


func _can_reach(thing: Interactable) -> bool:
	var place := thing.prompt_place()
	var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(global_position + EYES, place, WALLS))
	if hit.is_empty() or place.distance_to(hit["position"]) < 0.4:
		return true
	var wall := hit["collider"] as Node
	return wall != null and wall.is_ancestor_of(thing)
