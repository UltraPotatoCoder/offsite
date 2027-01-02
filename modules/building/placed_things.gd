class_name PlacedThings
extends Node3D
## Everything that players put down in the world, such as their tents. Put placed_things.tscn
## in a level, and see game/level.gd for the rest.
##
## Only the host puts something down or takes it away. A player picks the place, the host
## takes the item from them, and then everybody gets to see it.

## Something was put down or packed up. Sent on every PC.
signal changed
## The player on this PC put this down.
signal put_down(thing: PlacedThing)
## The player on this PC wants to sleep here.
signal slept_in(thing: PlacedThing)

## How much room there is between the player and what they are placing, in metres.
const GAP := 1.3
const TURN := deg_to_rad(15.0)
## The steepest slope that something can stand on.
const STEEPEST := deg_to_rad(20.0)
## How far the ground below may be from flat, in metres.
const ROUGHEST := 0.15
## How far away somebody can still put something down or pack it up.
const REACH := 6.0
## Ground, players and bikes can be in the way.
const IN_THE_WAY := 7
## How far above and below the player's feet it looks for the ground.
const LOOK := 1.5
const GOOD := Color(0.4, 0.9, 0.5, 0.45)
const BAD := Color(0.95, 0.3, 0.2, 0.45)
const HINT := "Left click to put it down, mouse wheel to turn it, right click to stop"

## These are set by the level. Finds the player with a peer id, or null.
var player_of := Callable()
## Both take a peer id and an item, on the host. The first takes the item away from the
## player, the second gives it back, and both return false when that is not possible.
var take_item := Callable()
var pack_item := Callable()
## Tells how high the water is at a position. Without it there is no water.
var water_height := Callable()

var _things: Dictionary[int, PlacedThing] = {}
var _next_number := 1
## What the player on this PC is choosing a place for, or null.
var _preview: PlacedThing
var _turned := 0.0
## Why it can't be put down here, or empty when it can.
var _problem := ""
var _paint := StandardMaterial3D.new()

@onready var _hint: Label = $Hint/Text


func _ready() -> void:
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hint.hide()
	Events.session_started.connect(func(is_host: bool) -> void:
		if not is_host:
			_ask_for_everything.rpc_id(1))
	Events.player_died.connect(func(_peer_id: int) -> void: stop_placing())
	SaveGame.register_section(&"building", _to_values, _from_values)


func _exit_tree() -> void:
	SaveGame.unregister_section(&"building")


func things() -> Array[PlacedThing]:
	return _things.values()


# --- Choosing a place ---------------------------------------------------------------

## Shows what [param item] looks like in front of the player, until they click.
func start_placing(item: StringName) -> void:
	stop_placing()
	_turned = 0.0
	_preview = _make(item)
	_preview.become_preview(_paint)
	add_child(_preview)
	_hint.show()


func stop_placing() -> void:
	if _preview != null:
		_preview.queue_free()
		_preview = null
		_hint.hide()


func _physics_process(_delta: float) -> void:
	if _preview == null:
		return
	var player: Node3D = player_of.call(multiplayer.get_unique_id())
	# A menu or the map can take the mouse away.
	if player == null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		stop_placing()
		return
	_problem = _fit_in_front_of(player)
	_paint.albedo_color = GOOD if _problem.is_empty() else BAD
	_hint.text = HINT if _problem.is_empty() else _problem


## Before everything else, because these keys do something else the rest of the time.
func _input(event: InputEvent) -> void:
	if _preview == null:
		return
	var click := event as InputEventMouseButton
	var button := click.button_index if click != null and click.pressed else MOUSE_BUTTON_NONE
	if button == MOUSE_BUTTON_LEFT or event.is_action_pressed("interact"):
		if _problem.is_empty():
			_ask_to_put_down.rpc_id(1, _preview.item, _preview.global_transform)
			stop_placing()
	elif button == MOUSE_BUTTON_RIGHT or event.is_action_pressed("pause"):
		stop_placing()
	elif button == MOUSE_BUTTON_WHEEL_UP:
		_turned += TURN
	elif button == MOUSE_BUTTON_WHEEL_DOWN:
		_turned -= TURN
	else:
		return
	get_viewport().set_input_as_handled()


## Lays the preview on the ground in front of the player. Returns what is wrong with that
## place, or an empty text.
func _fit_in_front_of(player: Node3D) -> String:
	var size := _preview.size
	var turn := Basis(Vector3.UP, player.global_rotation.y + _turned)
	var middle := player.global_position - player.global_basis.z * (size.z / 2.0 + GAP)
	var corners: Array[Vector3] = []
	var problem := ""
	for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
		var spot := middle + turn * (corner * size / 2.0)
		var ground := _ground_at(spot)
		var water: float = water_height.call(spot) if water_height.is_valid() else -INF
		if water > (ground.y if ground.is_finite() else spot.y - LOOK):
			problem = "Not in the water"
		elif not ground.is_finite():
			problem = "Too steep here"
		corners.append(ground if ground.is_finite() else spot)

	var centre := (corners[0] + corners[1] + corners[2] + corners[3]) / 4.0
	var up := (corners[3] - corners[1]).cross(corners[2] - corners[0]).normalized()
	_preview.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, up)) * turn, centre)
	if not problem.is_empty():
		return problem
	if up.angle_to(Vector3.UP) > STEEPEST:
		return "Too steep here"
	var below := _ground_at(centre)
	for ground: Vector3 in [below, corners[0]]:
		if not ground.is_finite() or absf((ground - centre).dot(up)) > ROUGHEST:
			return "The ground is too rough here"

	# Everything above the bumps in the ground has to be free.
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, size.y - ROUGHEST * 2.0, size.z)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = _preview.global_transform.translated_local(Vector3.UP * (size.y / 2.0 + ROUGHEST))
	query.collision_mask = IN_THE_WAY
	if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		return "Something is in the way"
	return ""


## INF when there is no ground that is about as high as [param place].
func _ground_at(place: Vector3) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			place + Vector3.UP * LOOK, place + Vector3.DOWN * LOOK, 1))
	return hit.get("position", Vector3.INF)


# --- On the host --------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func _ask_to_put_down(item: StringName, place: Transform3D) -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not _is_near(peer_id, place.origin):
		return
	if Items.has_item(item) and Items.get_item(item).can_be_placed() and take_item.call(peer_id, item):
		_add(item, place, peer_id)


@rpc("any_peer", "call_local", "reliable")
func _ask_to_pack_up(number: int) -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not _things.has(number) or not _is_near(peer_id, _things[number].global_position):
		return
	if pack_item.call(peer_id, _things[number].item):
		_take_away.rpc(number)


## From somebody who just joined.
@rpc("any_peer", "call_remote", "reliable")
func _ask_for_everything() -> void:
	if multiplayer.is_server():
		for number in _things:
			_show_thing.rpc_id(multiplayer.get_remote_sender_id(),
					number, _things[number].item, _things[number].global_transform, 0)


func _add(item: StringName, place: Transform3D, by: int) -> void:
	_show_thing.rpc(_next_number, item, place, by)
	_next_number += 1


func _is_near(peer_id: int, place: Vector3) -> bool:
	var player: Node3D = player_of.call(peer_id)
	return player != null and player.global_position.distance_to(place) < REACH


func _to_values() -> Dictionary:
	return { "things": things().map(func(thing: PlacedThing) -> Dictionary:
		return { "item": thing.item, "place": thing.global_transform }) }


func _from_values(values: Dictionary) -> void:
	for thing: Dictionary in values.get("things", []):
		if Items.has_item(thing["item"]) and Items.get_item(thing["item"]).can_be_placed():
			_add(thing["item"], thing["place"], 0)


# --- From the host ------------------------------------------------------------------

## [param by] is the player who just put it down, or 0 when it was there already.
@rpc("authority", "call_local", "reliable")
func _show_thing(number: int, item: StringName, place: Transform3D, by: int) -> void:
	var thing := _make(item)
	_things[number] = thing
	add_child(thing)
	thing.global_transform = place
	thing.packed_up.connect(func() -> void: _ask_to_pack_up.rpc_id(1, number))
	thing.slept_in.connect(func() -> void: slept_in.emit(thing))
	changed.emit()
	if by == multiplayer.get_unique_id():
		put_down.emit(thing)


@rpc("authority", "call_local", "reliable")
func _take_away(number: int) -> void:
	if _things.has(number):
		_things[number].queue_free()
		_things.erase(number)
		changed.emit()


func _make(item: StringName) -> PlacedThing:
	var thing: PlacedThing = (load(Items.get_item(item).placed_scene) as PackedScene).instantiate()
	thing.item = item
	return thing
