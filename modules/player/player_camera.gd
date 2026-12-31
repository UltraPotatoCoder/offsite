class_name PlayerCamera
extends Node3D
## The player's view, in third person or first person. V switches between them.
## On foot it is attached to the player, who turns with the mouse. On a bike and in a
## fall it follows by itself, and on a bike it swings back behind after a moment.

const MOUSE_SENSITIVITY := 0.003
const RETURN_AFTER_SECONDS := 1.5
const REST_PITCH := -0.2
## How far behind the bike the camera stays when it stands still.
const RIDE_LENGTH := 3.3
const NEAR := 0.05
const FIRST_PERSON_FOV := 80.0

var first_person := false

var _survivor: Survivor
## The seat of the bike, or null on foot and in a fall.
var _seat: Node3D
var _yaw := 0.0
var _seconds_since_look := 0.0
var _speed := 0.0
var _last_position := Vector3.ZERO

@onready var _arm: SpringArm3D = $SpringArm3D
@onready var _camera: Camera3D = $SpringArm3D/Camera3D
@onready var _rest_position := position
@onready var _rest_length := _arm.spring_length
@onready var _rest_fov := _camera.fov


func setup(survivor: Survivor) -> void:
	_survivor = survivor
	process_priority = 2
	_camera.near = NEAR


func ride(seat: Node3D) -> void:
	_seat = seat
	top_level = true
	_look_ahead()


## Watches the body tumble, from the side it was seen from before.
func watch_fall() -> void:
	_yaw = global_rotation.y
	_seat = null
	top_level = true
	_last_position = _survivor.hips_transform().origin


func walk() -> void:
	var pitch := global_rotation.x
	_seat = null
	top_level = false
	transform = Transform3D(Basis.from_euler(Vector3(pitch, 0.0, 0.0)), _rest_position)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_view"):
		first_person = not first_person
		get_viewport().set_input_as_handled()
	elif top_level and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * MOUSE_SENSITIVITY
		rotation.x = clampf(rotation.x - event.relative.y * MOUSE_SENSITIVITY, -1.2, 0.6)
		_seconds_since_look = 0.0


func _process(delta: float) -> void:
	var falling := _survivor.is_falling()
	var from_eyes := first_person and not falling
	_survivor.hide_head(from_eyes)
	_seconds_since_look += delta

	var place := _survivor.hips_transform().origin
	if top_level:
		var moved := place.distance_to(_last_position)
		if moved > 15.0:
			_look_ahead()
			moved = 0.0
		_speed = lerpf(_speed, minf(moved / maxf(delta, 0.001), 60.0), 1.0 - exp(-4.0 * delta))
		if is_instance_valid(_seat) and _seconds_since_look > RETURN_AFTER_SECONDS and _speed > 2.0:
			_swing_back(1.0 - exp(-(8.0 if from_eyes else 3.0) * delta))
		if from_eyes:
			global_position = _survivor.eye_position()
		else:
			global_position = place + Vector3.UP * (0.45 if _seat != null else 0.3)
		var roll := 0.0
		if from_eyes and is_instance_valid(_seat):
			roll = _seat.global_rotation.z * 0.5
		global_basis = Basis.from_euler(Vector3(rotation.x, _yaw, roll))
	else:
		_speed = 0.0
		position = Vector3(0.0, 1.66, -0.12) if from_eyes else _rest_position
	_last_position = place

	var length := RIDE_LENGTH + _speed * 0.03 if _seat != null else _rest_length
	_arm.spring_length = 0.0 if from_eyes else length
	_camera.fov = (FIRST_PERSON_FOV if from_eyes else _rest_fov) + _speed * 0.35


func _look_ahead() -> void:
	_last_position = _seat.global_position if _seat != null else global_position
	if _seat != null:
		_swing_back(1.0)


func _swing_back(amount: float) -> void:
	var forward := -_seat.global_basis.z
	var climb := asin(clampf(forward.y, -1.0, 1.0))
	var rest := climb if first_person else REST_PITCH + climb * 0.5
	_yaw = lerp_angle(_yaw, atan2(-forward.x, -forward.z), amount)
	rotation.x = lerpf(rotation.x, rest, amount)
