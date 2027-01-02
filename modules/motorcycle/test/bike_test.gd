extends Node3D
## Press F6 here to try the bike without the rest of the game: flat ground in the
## middle, bumps to the north, hills all around, a ramp, a kerb, a wall and a pond.

const SIZE := 240
const FLAT_RADIUS := 25.0
const POND := Vector2(23.0, 7.5)
const POND_RADIUS := 8.0
const WATER_LEVEL := -0.1

var _noise := FastNoiseLite.new()


func _ready() -> void:
	_noise.seed = 3
	_noise.frequency = 0.012
	_build_ground()
	Motorcycle.water_height = water_height
	CapsulePlayer.water_height = water_height
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if captured else Input.MOUSE_MODE_CAPTURED


func height_at(x: float, z: float) -> float:
	var away := smoothstep(FLAT_RADIUS, FLAT_RADIUS + 50.0, Vector2(x, z).length())
	var hills := (_noise.get_noise_2d(x, z) + 0.35) * 22.0
	var bumps := 0.0
	if absf(x) < 8.0 and z < -10.0:
		bumps = 0.22 * (1.0 - cos((z + 10.0) * 1.1))
		away *= smoothstep(0.0, 8.0, absf(x))
	var pond := 2.6 * smoothstep(POND_RADIUS, 2.0, Vector2(x, z).distance_to(POND))
	return hills * away + bumps - pond


func water_height(place: Vector3) -> float:
	return WATER_LEVEL if Vector2(place.x, place.z).distance_to(POND) < POND_RADIUS else -INF


func _build_ground() -> void:
	var heights := PackedFloat32Array()
	for z in SIZE + 1:
		for x in SIZE + 1:
			heights.append(height_at(x - SIZE / 2.0, z - SIZE / 2.0))
	var shape := HeightMapShape3D.new()
	shape.map_width = SIZE + 1
	shape.map_depth = SIZE + 1
	shape.map_data = heights
	$Ground/Shape.shape = shape

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for z in SIZE:
		for x in SIZE:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1),
					Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var height := heights[(z + corner.y) * (SIZE + 1) + x + corner.x]
				surface.set_color(Color("8a6f4a").lerp(Color("5d7a3a"), clampf(height / 5.0, 0.0, 1.0))
						* (0.94 + 0.06 * float(hash(Vector2i(x, z)) % 100) / 100.0))
				surface.add_vertex(Vector3(x + corner.x - SIZE / 2.0, height, z + corner.y - SIZE / 2.0))
	surface.generate_normals()
	$Ground/Mesh.mesh = surface.commit()
