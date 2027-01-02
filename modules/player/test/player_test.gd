extends Node3D
## Press F6 here to try the player without the rest of the game: walls to climb, a low
## tunnel, a tall corridor for the camera, towers to fall from, a pool, a door and a bike.

const GREY := Color("8d8f88")
const ORANGE := Color("c07a3a")
const WATER_LEVEL := -0.25
## The pool: x, z, width and length.
const POOL := Rect2(8.0, -16.0, 12.0, 14.0)

var _door_open := false
var _door: Node3D


func _ready() -> void:
	# The ground, in four pieces around the pool.
	_box(Vector3(-26.0, -2.0, 0.0), Vector3(68.0, 4.0, 80.0), GREY)
	_box(Vector3(30.0, -2.0, 0.0), Vector3(20.0, 4.0, 80.0), GREY)
	_box(Vector3(14.0, -2.0, -28.0), Vector3(12.0, 4.0, 24.0), GREY)
	_box(Vector3(14.0, -2.0, 19.0), Vector3(12.0, 4.0, 42.0), GREY)
	_box(Vector3(14.0, -3.5, -9.0), Vector3(12.0, 1.0, 14.0), GREY)
	_add_water()

	# Walls of several heights. The last one is too high to climb.
	for i in 5:
		var height: float = [0.3, 0.6, 1.0, 1.6, 2.4][i]
		_box(Vector3(-8.0 + i * 3.0, height / 2.0, -8.0), Vector3(2.5, height, 1.5), ORANGE)
		_sign(Vector3(-8.0 + i * 3.0, height + 0.4, -8.0), "%.1f m" % height)

	# A tunnel that is only high enough to crouch through.
	_box(Vector3(-16.0, 1.9, -8.0), Vector3(3.0, 1.0, 6.0), GREY)
	_box(Vector3(-17.75, 1.2, -8.0), Vector3(0.5, 2.4, 6.0), GREY)
	_box(Vector3(-14.25, 1.2, -8.0), Vector3(0.5, 2.4, 6.0), GREY)
	_sign(Vector3(-16.0, 2.8, -5.0), "Crouch")

	# A narrow corridor with a corner, where the camera has to stay inside.
	_box(Vector3(-20.0, 1.5, 6.0), Vector3(0.3, 3.0, 10.0), GREY)
	_box(Vector3(-18.0, 1.5, 7.0), Vector3(0.3, 3.0, 8.0), GREY)
	_box(Vector3(-16.0, 1.5, 1.0), Vector3(8.0, 3.0, 0.3), GREY)
	_box(Vector3(-15.0, 1.5, 3.0), Vector3(6.0, 3.0, 0.3), GREY)

	# Towers with steps of 1.5 m to climb: 3 m does not hurt, 6 m knocks you down.
	for i in 4:
		var height := 1.5 * (i + 1)
		_box(Vector3(-8.0 + i * 3.0, height / 2.0, 12.0), Vector3(3.0, height, 3.0), ORANGE)
		_sign(Vector3(-8.0 + i * 3.0, height + 0.4, 12.0), "%.1f m" % height)

	_add_door()
	# In the game the level does this.
	Events.player_died.connect(func(_peer_id: int) -> void:
		await get_tree().create_timer(3.0).timeout
		$Player.wake_up()
		$Player.look_towards(0.0)
		$Player.position = Vector3(0.0, 0.1, 0.0))
	CapsulePlayer.water_height = _water_height
	Motorcycle.water_height = _water_height
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if captured else Input.MOUSE_MODE_CAPTURED


func _water_height(place: Vector3) -> float:
	return WATER_LEVEL if POOL.has_point(Vector2(place.x, place.z)) else -INF


func _add_water() -> void:
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = POOL.size
	water.mesh = plane
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.16, 0.36, 0.4, 0.7)
	material.roughness = 0.1
	water.material_override = material
	water.position = Vector3(POOL.get_center().x, WATER_LEVEL, POOL.get_center().y)
	add_child(water)
	# A ramp to walk out. Everywhere else you climb.
	var ramp := _box(Vector3(14.0, -1.45, -4.6), Vector3(4.0, 0.3, 7.0), GREY)
	ramp.rotation.x = -0.46


## A door is a wall with an Interactable in it. This one only works on this PC.
func _add_door() -> void:
	_box(Vector3(3.0, 1.5, 6.0), Vector3(3.0, 3.0, 0.3), GREY)
	_box(Vector3(7.2, 1.5, 6.0), Vector3(3.0, 3.0, 0.3), GREY)
	_door = _box(Vector3(5.1, 1.1, 6.0), Vector3(1.2, 2.2, 0.12), ORANGE)
	var handle := Interactable.new()
	handle.text = "Open"
	handle.prompt_position = Vector3(0.0, 0.3, 0.0)
	var reach := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 1.3
	reach.shape = ball
	handle.add_child(reach)
	_door.add_child(handle)
	handle.used.connect(func(_peer_id: int) -> void:
		_door_open = not _door_open
		handle.text = "Close" if _door_open else "Open"
		_door.position.x = 6.4 if _door_open else 5.1)


func _box(middle: Vector3, size: Vector3, colour: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.9
	mesh.material = material
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	body.add_child(visual)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	body.position = middle
	add_child(body)
	return body


func _sign(place: Vector3, text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = place
	add_child(label)
