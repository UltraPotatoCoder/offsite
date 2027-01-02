extends StaticBody3D
## A small loop of sand with two jumps, for the test scenes of this module.

const SIZE := 200
const STRAIGHT := 80.0
const RADIUS := 22.0
const HALF_WIDTH := 5.0
## Where the middle of each jump is along x, on which straight, and how high it is.
const JUMPS: Array[Vector3] = [Vector3(22, 1, 1.6), Vector3(0, -1, 2.0)]


## Once around from the start line, which is on the southern straight and goes east.
static func points() -> PackedVector3Array:
	var curve := Curve2D.new()
	curve.add_point(Vector2(-25.0, RADIUS))
	for end: float in [1.0, -1.0]:
		for i in 25:
			var angle := PI * i / 24.0
			curve.add_point(Vector2(end * (STRAIGHT / 2.0 + sin(angle) * RADIUS), end * cos(angle) * RADIUS))
	curve.add_point(Vector2(-25.0, RADIUS))
	var found := PackedVector3Array()
	for i in int(curve.get_baked_length() / 2.0):
		var place := curve.sample_baked(i * 2.0)
		found.append(Vector3(place.x, height_at(place.x, place.y), place.y))
	return found


static func height_at(x: float, z: float) -> float:
	var nearest := Vector2(clampf(x, -STRAIGHT / 2.0, STRAIGHT / 2.0), 0.0)
	var beside := absf(Vector2(x, z).distance_to(nearest) - RADIUS)
	# Banks outside the corners and low dunes around it all.
	var height := 0.5 * smoothstep(HALF_WIDTH + 12.0, HALF_WIDTH + 40.0, beside) * (2.0 + sin(x * 0.07) + cos(z * 0.09)) * 2.0
	if absf(x) > STRAIGHT / 2.0 and Vector2(x, z).distance_to(nearest) > RADIUS:
		height += 0.16 * clampf(beside, 0.0, HALF_WIDTH + 2.0)
	for jump in JUMPS:
		if signf(z) == jump.y:
			height += jump.z * smoothstep(12.0, 3.0, absf(x - jump.x)) * smoothstep(HALF_WIDTH + 3.0, HALF_WIDTH, beside)
	return height


func _ready() -> void:
	var heights := PackedFloat32Array()
	for z in SIZE + 1:
		for x in SIZE + 1:
			heights.append(height_at(x - SIZE / 2.0, z - SIZE / 2.0))
	var shape := HeightMapShape3D.new()
	shape.map_width = SIZE + 1
	shape.map_depth = SIZE + 1
	shape.map_data = heights
	var solid := CollisionShape3D.new()
	solid.shape = shape
	add_child(solid)

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for z in SIZE:
		for x in SIZE:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1),
					Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var place := Vector2(x + corner.x - SIZE / 2.0, z + corner.y - SIZE / 2.0)
				var nearest := Vector2(clampf(place.x, -STRAIGHT / 2.0, STRAIGHT / 2.0), 0.0)
				var beside := absf(place.distance_to(nearest) - RADIUS)
				surface.set_color(Color("9a6b42").lerp(Color("d9b678"), smoothstep(HALF_WIDTH - 1.0, HALF_WIDTH + 2.0, beside))
						* (0.95 + 0.05 * float(hash(Vector2i(x, z)) % 100) / 100.0))
				surface.add_vertex(Vector3(place.x, heights[(z + corner.y) * (SIZE + 1) + x + corner.x], place.y))
	surface.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.95
	var model := MeshInstance3D.new()
	model.mesh = surface.commit()
	model.material_override = material
	add_child(model)
