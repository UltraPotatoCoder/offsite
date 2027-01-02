class_name PlayerCamera
extends Node3D
## The player's view. V steps through three distances behind the player, then first person.
## On foot it is attached to the player, who turns with the mouse. On a bike and in a
## fall it follows by itself, and on a bike it swings back behind after a moment.

const MOUSE_SENSITIVITY := 0.003
const RETURN_AFTER_SECONDS := 1.5
const REST_PITCH := -0.2
## How far behind the player the camera is in each third-person view, on foot and on a bike.
const WALK_LENGTHS: Array[float] = [3.0, 4.2, 6.0]
const RIDE_LENGTHS: Array[float] = [2.6, 3.8, 5.6]
const NEAR := 0.05
const FIRST_PERSON_FOV := 80.0
const EYES := Vector3(0.0, 1.66, -0.12)
## In first person the view stays this close to the middle of the body, so that it never
## gets into a wall.
const MAX_EYES_AHEAD := 0.3
## Pushed this close by a wall, the camera would look into the player's own head.
const TOO_CLOSE := 0.6

## 0 to 2 are the third-person distances, and 3 is first person.
var view := 0

var _survivor: Survivor
## The seat of the bike, or null on foot and in a fall.
var _seat: Node3D
var _yaw := 0.0
var _seconds_since_look := 0.0
var _speed := 0.0
var _last_position := Vector3.ZERO
## How high the camera looks from on foot, and whether first person follows the head.
var _height := 1.6
var _follows_head := false

@onready var _arm: SpringArm3D = $SpringArm3D
@onready var _camera: Camera3D = $SpringArm3D/Camera3D
@onready var _rest_fov := _camera.fov


func setup(survivor: Survivor) -> void:
	_survivor = survivor
	process_priority = 2
	_camera.near = NEAR


func is_first_person() -> bool:
	return view == WALK_LENGTHS.size()


## For crouching, swimming and climbing. In first person the view normally stays still,
## and with [param follows_head] it goes where the head goes.
func set_height(height: float, follows_head: bool) -> void:
	_height = height
	_follows_head = follows_head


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
	transform = Transform3D(Basis.from_euler(Vector3(pitch, 0.0, 0.0)), Vector3.UP * _height)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_view"):
		view = (view + 1) % (WALK_LENGTHS.size() + 1)
		get_viewport().set_input_as_handled()
	elif top_level and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * MOUSE_SENSITIVITY
		rotation.x = clampf(rotation.x - event.relative.y * MOUSE_SENSITIVITY, -1.2, 0.6)
		_seconds_since_look = 0.0


func _process(delta: float) -> void:
	var falling := _survivor.is_falling()
	var from_eyes := is_first_person() and not falling
	_survivor.hide_head(from_eyes or not falling and _arm.get_hit_length() < TOO_CLOSE)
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
			roll = -_survivor.lean()
		global_basis = Basis.from_euler(Vector3(rotation.x, _yaw, roll))
	else:
		_speed = 0.0
		var target := _eyes_on_foot() if from_eyes else Vector3.UP * _height
		position = position.lerp(target, 1.0 - exp(-14.0 * delta))
	_last_position = place

	if from_eyes:
		_arm.spring_length = 0.0
	else:
		var riding := _seat != null
		var step := 1 if is_first_person() else view
		var length := RIDE_LENGTHS[step] + _speed * 0.03 if riding else WALK_LENGTHS[step]
		_arm.spring_length = lerpf(_arm.spring_length, length, 1.0 - exp(-10.0 * delta))
	_camera.fov = (FIRST_PERSON_FOV if from_eyes else _rest_fov) + _speed * 0.35


func _eyes_on_foot() -> Vector3:
	if not _follows_head:
		return EYES
	var eyes: Vector3 = get_parent().to_local(_survivor.eye_position())
	var ahead := Vector2(eyes.x, eyes.z).limit_length(MAX_EYES_AHEAD)
	return Vector3(ahead.x, eyes.y, ahead.y)


func _look_ahead() -> void:
	_last_position = _seat.global_position if _seat != null else global_position
	if _seat != null:
		_swing_back(1.0)


func _swing_back(amount: float) -> void:
	var forward := -_seat.global_basis.z
	var climb := asin(clampf(forward.y, -1.0, 1.0))
	var rest := climb if is_first_person() else REST_PITCH + climb * 0.5
	_yaw = lerp_angle(_yaw, atan2(-forward.x, -forward.z), amount)
	rotation.x = lerpf(rotation.x, rest, amount)
