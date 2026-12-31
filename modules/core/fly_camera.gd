class_name FlyCamera
extends Camera3D
## A camera to look around with in test scenes: WASD and the mouse, Space and Ctrl for up
## and down, Shift for fast, Esc to free the mouse.

const SPEED := 20.0
const FAST_SPEED := 400.0
const MOUSE_SENSITIVITY := 0.003


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= event.relative.x * MOUSE_SENSITIVITY
		rotation.x = clampf(rotation.x - event.relative.y * MOUSE_SENSITIVITY, -1.5, 1.5)
	elif event.is_action_pressed("pause"):
		var free := Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if free else Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := basis * Vector3(input.x, 0.0, input.y)
	direction.y += Input.get_axis("fly_down", "jump")
	position += direction.limit_length() * (FAST_SPEED if Input.is_action_pressed("sprint") else SPEED) * delta
