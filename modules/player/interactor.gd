class_name PlayerInteractor
extends Node3D
## Finds the Interactable that the player means for each key, shows its text, and uses it.
## The player turns it on while on foot, only on their own PC.

## The actions that an Interactable can have, and the key shown for each.
const KEYS: Dictionary[StringName, String] = { &"interact": "E", &"bike_bags": "F" }
## Nothing behind a wall can be used, unless the wall itself is the thing, such as a door.
const WALLS := 1
const CHEST := Vector3(0.0, 0.9, 0.0)
const EYES := Vector3(0.0, 1.3, 0.0)
## How much nearer something feels, in metres, when you look straight at it.
const LOOKING_AT := 1.5
## More than anything in reach can be away.
const LAST := 100.0

var active := false:
	set(value):
		active = value
		_targets.clear()
		for prompt: Label3D in _prompts.values():
			prompt.hide()
		set_physics_process(value)
		set_process_unhandled_input(value)

## What each key would use now.
var _targets: Dictionary[StringName, Interactable] = {}
var _prompts: Dictionary[StringName, Label3D] = {}
var _body := SphereShape3D.new()


func _ready() -> void:
	_body.radius = 0.5
	for action in KEYS:
		var prompt: Label3D = $Prompt.duplicate()
		prompt.top_level = true
		add_child(prompt)
		_prompts[action] = prompt
	active = false


func _physics_process(_delta: float) -> void:
	_find()
	for action in KEYS:
		var prompt := _prompts[action]
		prompt.visible = _targets.has(action)
		if prompt.visible:
			prompt.text = "%s  %s" % [KEYS[action], _targets[action].text]
			prompt.global_position = _targets[action].prompt_place()


func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	for action in KEYS:
		if event.is_action_pressed(action) and _targets.has(action):
			if is_instance_valid(_targets[action]) and _targets[action].enabled:
				get_viewport().set_input_as_handled()
				_targets[action].used.emit(multiplayer.get_unique_id())
			return


func _find() -> void:
	_targets.clear()
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _body
	query.transform.origin = global_position + CHEST
	query.collision_mask = Interactable.LAYER
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var camera := get_viewport().get_camera_3d()
	var looking := -camera.global_basis.z if camera != null else -global_basis.z
	var nearest: Dictionary[StringName, float] = {}
	for hit in get_world_3d().direct_space_state.intersect_shape(query, 16):
		var found := hit["collider"] as Interactable
		if found == null or not found.enabled:
			continue
		var way := found.prompt_place() - global_position - CHEST
		var distance := way.length() - LOOKING_AT * way.normalized().dot(looking)
		if found.goes_last:
			distance += LAST
		if distance < nearest.get(found.action, INF) and _can_reach(found):
			_targets[found.action] = found
			nearest[found.action] = distance


func _can_reach(thing: Interactable) -> bool:
	var place := thing.prompt_place()
	var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(global_position + EYES, place, WALLS))
	if hit.is_empty() or place.distance_to(hit["position"]) < 0.4:
		return true
	var wall := hit["collider"] as Node
	return wall != null and wall.is_ancestor_of(thing)
