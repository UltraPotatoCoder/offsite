extends Node3D
## Press F6 here to walk or ride past the five buildings made with the kit. Nothing else of
## the game is loaded. Escape frees the mouse.

const Shapes := preload("res://modules/places/kit/shapes.gd")
const Library := preload("res://modules/places/kit/library.gd")
const GRASS := Color("56632f")
const ASPHALT := Color("605f5c")
const PAINT := Color("b5ad94")
const ROAD_Z := 27.0


func _ready() -> void:
	# Flat ground to stand on, a little under the floors.
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)
	add_child(body)

	var kit := Shapes.new(4)
	kit.box("concrete", Transform3D(Basis(), Vector3(0.0, -0.52, 0.0)), Vector3(600.0, 1.0, 600.0), GRASS, 0.0)
	kit.box("concrete", Transform3D(Basis(), Vector3(0.0, -0.49, ROAD_Z)), Vector3(400.0, 1.0, 8.0), ASPHALT, 0.0)
	for i in 60:
		kit.box("concrete", Transform3D(Basis(), Vector3(-180.0 + i * 6.0, 0.015, ROAD_Z)), Vector3(2.6, 0.01, 0.16), PAINT, 0.0)
	var model := MeshInstance3D.new()
	model.mesh = kit.build(Library.materials())
	add_child(model)

	# No water here.
	CapsulePlayer.water_height = _water_height
	Motorcycle.water_height = _water_height
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if captured else Input.MOUSE_MODE_CAPTURED


func _water_height(_place: Vector3) -> float:
	return -INF
