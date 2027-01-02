class_name CapsulePlayer
extends CharacterBody3D
## The player, who walks, rides, falls and gets hurt. The capsule is only what bumps into
## things: the visible body is the Survivor node. Step 2 adds the rest of the movement.
## Each PC moves its own player, and the synchronizer sends it to the others.

const SPEED := 6.0
const JUMP_SPEED := 5.0
## Flying is only for testing. Shift crosses the whole map in under a minute.
const FLY_SPEED := 30.0
const FAST_FLY_SPEED := 400.0
const MOUSE_SENSITIVITY := 0.003
const MAX_HEALTH := 100.0
const HEAL_AFTER_SECONDS := 8.0
const HEAL_PER_SECOND := 2.0
## The shortest and longest time on the ground after a fall.
const DOWN_SECONDS := Vector2(1.8, 6.0)
const STAND_UP_SECONDS := 0.35
const COLOURS: Array[Color] = [
	Color("b5392b"), Color("3f7cac"), Color("d9a441"), Color("6a994e"),
]

## Set before the node enters the tree.
var peer_id := 1
var slot := 0
var flying := false

## Sent to the others, so that they see the fall too.
@export var fall_speed := Vector3.ZERO
@export var is_down := false:
	set(value):
		if value != is_down:
			is_down = value
			if is_node_ready():
				_on_down_changed()

## Standing up on the bike. Sent to the others too.
@export var is_standing := false:
	set(value):
		if value != is_standing:
			is_standing = value
			Events.rider_stood.emit(peer_id, value)

var health := MAX_HEALTH
## From 0 to 1. Step 7 sets it from the gear you wear.
var protection := 0.0

var _seat: Node3D
var _holds: Array[Node3D] = []
## 0 when sitting on the bike, 1 when standing.
var _standing := 0.0
var _seconds_down := 0.0
var _seconds_since_hurt := 0.0
var _last_position := Vector3.ZERO
var _seen_speed := Vector3.ZERO
var _ride_speed := 0.0

@onready var _survivor: Survivor = $Survivor
@onready var _pivot: PlayerCamera = $CameraPivot
@onready var _camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D


func _enter_tree() -> void:
	set_multiplayer_authority(peer_id)


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOURS[slot]
	_survivor.set_accent(material)
	$NameLabel.text = "Player %d" % (slot + 1)
	$NameLabel.visible = not is_multiplayer_authority()

	set_physics_process(is_multiplayer_authority())
	set_process_unhandled_input(is_multiplayer_authority())
	_pivot.setup(_survivor)
	_pivot.set_process(is_multiplayer_authority())
	_pivot.set_process_unhandled_input(is_multiplayer_authority())
	if is_multiplayer_authority():
		$CameraPivot/SpringArm3D.add_excluded_object(get_rid())
		_camera.make_current()
		_change_health(0.0)

	_last_position = global_position
	Events.ride_started.connect(_on_ride_started)
	Events.ride_ended.connect(_on_ride_ended)
	Events.rider_thrown.connect(_on_rider_thrown)
	Events.riders_requested.emit()
	if is_down:
		_on_down_changed()


func _unhandled_input(event: InputEvent) -> void:
	if _seat != null:
		if event.is_action_pressed("stand_on_bike"):
			is_standing = not is_standing
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		_pivot.rotation.x = clampf(_pivot.rotation.x - event.relative.y * MOUSE_SENSITIVITY, -1.2, 0.6)
	elif event.is_action_pressed("fly") and OS.is_debug_build():
		flying = not flying
		$CollisionShape3D.disabled = flying
		velocity = Vector3.ZERO


## Turns the body and camera, in radians. 0 is north, a quarter turn is west.
func look_towards(yaw: float) -> void:
	rotation.y = yaw
	_pivot.rotation.x = -0.15


func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if flying:
			_fly(input)
			return
		if is_on_floor() and Input.is_action_just_pressed("jump"):
			velocity.y = JUMP_SPEED
	if flying:
		return
	if not is_on_floor():
		velocity += get_gravity() * delta

	var direction := basis * Vector3(input.x, 0.0, input.y)
	velocity.x = direction.x * SPEED
	velocity.z = direction.z * SPEED
	var falling := -velocity.y
	var was_on_floor := is_on_floor()
	move_and_slide()
	if is_on_floor() and not was_on_floor:
		_land(falling, Vector3(velocity.x, -2.0, velocity.z))


## Goes where the camera looks, with Space to rise and Ctrl to sink.
func _fly(input: Vector2) -> void:
	var direction := _camera.global_basis * Vector3(input.x, 0.0, input.y)
	direction.y += Input.get_axis("fly_down", "jump")
	velocity = direction.limit_length() * (FAST_FLY_SPEED if Input.is_action_pressed("sprint") else FLY_SPEED)
	move_and_slide()


func _process(delta: float) -> void:
	if is_multiplayer_authority() and health < MAX_HEALTH:
		_seconds_since_hurt += delta
		if _seconds_since_hurt > HEAL_AFTER_SECONDS:
			_change_health(HEAL_PER_SECOND * delta)

	if is_down:
		_seconds_down += delta
		if is_multiplayer_authority():
			global_position = _survivor.hips_transform().origin
			if (_survivor.is_lying_still() and _seconds_down > DOWN_SECONDS.x) or _seconds_down > DOWN_SECONDS.y:
				_stand_up()
	elif is_instance_valid(_seat):
		global_transform = _seat.global_transform
		_standing = move_toward(_standing, float(is_standing), delta / STAND_UP_SECONDS)
		# Worked out from the movement, as below.
		var speed := global_position.distance_to(_last_position) / maxf(delta, 0.001)
		_ride_speed = lerpf(_ride_speed, minf(speed, 60.0), 1.0 - exp(-5.0 * delta))
		_survivor.ride(_holds, smoothstep(0.0, 1.0, _standing), _ride_speed)
	else:
		# Worked out from the movement, so it is the same for players on other PCs.
		var moved := (global_position - _last_position) / maxf(delta, 0.001)
		_seen_speed = _seen_speed.lerp(moved.limit_length(20.0), 1.0 - exp(-12.0 * delta))
		var in_air := absf(_seen_speed.y) > 2.0 and absf(_seen_speed.y) > Vector2(_seen_speed.x, _seen_speed.z).length()
		var on_floor := is_on_floor() if is_multiplayer_authority() else not in_air
		_survivor.walk(global_basis.inverse() * _seen_speed, on_floor, delta)
	_last_position = global_position


# --- Riding -------------------------------------------------------------------------

func _on_ride_started(rider_id: int, seat: Node3D, holds: Array[Node3D]) -> void:
	if rider_id != peer_id or _seat == seat:
		return
	if is_down and is_multiplayer_authority():
		is_down = false
	flying = false
	_seat = seat
	_holds = holds
	_standing = 0.0
	_ride_speed = 0.0
	_last_position = seat.global_position
	_survivor.wear_helmet(true)
	_set_on_foot(false)
	_pivot.ride(seat)
	# For somebody who joined late, when this player was already standing.
	if is_standing:
		Events.rider_stood.emit(peer_id, true)


func _on_ride_ended(rider_id: int, exit: Transform3D) -> void:
	if rider_id != peer_id or _seat == null:
		return
	_leave_seat()
	global_transform = exit
	_last_position = global_position
	if not is_down:
		_set_on_foot(true)
		_pivot.walk()


func _leave_seat() -> void:
	_seat = null
	if is_multiplayer_authority():
		is_standing = false
	_survivor.wear_helmet(false)


## Turns walking and bumping into things on or off.
func _set_on_foot(on_foot: bool) -> void:
	velocity = Vector3.ZERO
	$CollisionShape3D.set_deferred("disabled", not on_foot)
	$NameLabel.position.y = 2.1 if on_foot else 1.3
	set_physics_process(on_foot and is_multiplayer_authority())
	set_process_unhandled_input(is_multiplayer_authority() and not is_down)


# --- Falling and health -------------------------------------------------------------

func _on_rider_thrown(rider_id: int, speed: Vector3, impact: float) -> void:
	if rider_id == peer_id and is_multiplayer_authority():
		_hurt(Falls.damage(impact, protection))
		_knock_down(speed)


func _land(impact: float, speed: Vector3) -> void:
	_hurt(Falls.damage(impact, protection))
	if impact > Falls.KNOCK_DOWN_SPEED:
		_knock_down(speed)


func _knock_down(speed: Vector3) -> void:
	fall_speed = speed
	is_down = true


func _stand_up() -> void:
	var hips := _survivor.hips_transform().origin
	var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(hips + Vector3.UP * 0.6, hips + Vector3.DOWN * 3.0, 1))
	global_transform = Transform3D(
			Basis(Vector3.UP, _pivot.global_rotation.y), hit.get("position", hips) + Vector3.UP * 0.05)
	is_down = false


## Runs on every PC. Each one lets its own copy of the body tumble.
func _on_down_changed() -> void:
	if is_down:
		_leave_seat()
		_seconds_down = 0.0
		_set_on_foot(false)
		_survivor.fall(fall_speed)
		_pivot.watch_fall()
	else:
		_survivor.get_up(_survivor.hips_transform())
		_last_position = global_position
		_seen_speed = Vector3.ZERO
		_set_on_foot(true)
		_pivot.walk()


## Falls alone never kill. Dying arrives in Step 5.
func _hurt(amount: float) -> void:
	if amount > 0.0:
		_seconds_since_hurt = 0.0
		_change_health(-minf(amount, health - 1.0))


func _change_health(change: float) -> void:
	health = clampf(health + change, 0.0, MAX_HEALTH)
	Events.health_changed.emit(health, MAX_HEALTH)
