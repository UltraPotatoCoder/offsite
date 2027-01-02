extends RefCounted
## A small piece of land for the animal test and the animal check: low hills, a lake and a wall.

const HALF_SIZE := 128
const LAKE := Vector2(45.0, -40.0)
const LAKE_SIZE := 22.0
const WATER_LEVEL := -1.0
const WALL := Vector3(-30.0, 0.0, 0.0)
const WALL_SIZE := Vector3(1.0, 6.0, 16.0)


static func height(place: Vector3) -> float:
	var hills := sin(place.x * 0.045) * 1.6 + sin(place.z * 0.06 + 1.0) * 1.2 + 2.0
	var shore := smoothstep(LAKE_SIZE * 1.4, LAKE_SIZE * 0.5, Vector2(place.x, place.z).distance_to(LAKE))
	return lerpf(hills, -4.0, shore)


static func water(place: Vector3) -> float:
	return WATER_LEVEL if Vector2(place.x, place.z).distance_to(LAKE) < LAKE_SIZE * 1.4 else -INF


static func add_wall(to: Node3D) -> void:
	var shape := BoxShape3D.new()
	shape.size = WALL_SIZE
	var mesh := BoxMesh.new()
	mesh.size = WALL_SIZE
	var wall := StaticBody3D.new()
	var solid := CollisionShape3D.new()
	solid.shape = shape
	wall.add_child(solid)
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	wall.add_child(shown)
	wall.position = WALL + Vector3.UP * (height(WALL) + 2.0)
	to.add_child(wall)


## The ground as something to see and stand on.
static func add_ground(to: Node3D, material: Material) -> void:
	var size := HALF_SIZE * 2 + 1
	var heights := PackedFloat32Array()
	heights.resize(size * size)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	for z in size:
		for x in size:
			var place := Vector3(x - HALF_SIZE, 0.0, z - HALF_SIZE)
			place.y = height(place)
			heights[z * size + x] = place.y
			tool.add_vertex(place)
			if x > 0 and z > 0:
				var i := z * size + x
				for corner: int in [i - size - 1, i - size, i, i - size - 1, i, i - 1]:
					tool.add_index(corner)
	tool.generate_normals()
	var shown := MeshInstance3D.new()
	shown.mesh = tool.commit()
	to.add_child(shown)
	var shape := HeightMapShape3D.new()
	shape.map_width = size
	shape.map_depth = size
	shape.map_data = heights
	var solid := CollisionShape3D.new()
	solid.shape = shape
	var body := StaticBody3D.new()
	body.add_child(solid)
	to.add_child(body)
