class_name CapsulePlayer
extends CharacterBody3D
## Stand-in player for exploring the map. Step 2 replaces it with the real one.
## Each PC moves its own capsule, and the synchronizer sends it to the others.

const SPEED := 6.0
const JUMP_SPEED := 5.0
## Flying is only for testing. Shift crosses the whole map in under a minute.
const FLY_SPEED := 30.0
const FAST_FLY_SPEED := 400.0
const MOUSE_SENSITIVITY := 0.003
const COLOURS: Array[Color] = [
	Color("b5392b"), Color("3f7cac"), Color("d9a441"), Color("6a994e"),
]

## Set before the node enters the tree.
var peer_id := 1
var slot := 0
var flying := false

@onready var _pivot: Node3D = $CameraPivot
@onready var _camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D


func _enter_tree() -> void:
	set_multiplayer_authority(peer_id)


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOURS[slot]
	$Body.material_override = material
	$NameLabel.text = "Player %d" % (slot + 1)
	$NameLabel.visible = not is_multiplayer_authority()

	set_physics_process(is_multiplayer_authority())
	set_process_unhandled_input(is_multiplayer_authority())
	if is_multiplayer_authority():
		$CameraPivot/SpringArm3D.add_excluded_object(get_rid())
		_camera.make_current()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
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
	move_and_slide()


## Goes where the camera looks, with Space to rise and Ctrl to sink.
func _fly(input: Vector2) -> void:
	var direction := _camera.global_basis * Vector3(input.x, 0.0, input.y)
	direction.y += Input.get_axis("fly_down", "jump")
	velocity = direction.limit_length() * (FAST_FLY_SPEED if Input.is_action_pressed("sprint") else FLY_SPEED)
	move_and_slide()
