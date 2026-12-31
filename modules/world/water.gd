extends Node3D
## The sea, which follows the camera so it always reaches the horizon, and one strip of
## water per piece of river.

const SEA_REACH := 24000.0
## Rivers reach under their banks, so there is never a gap at the edge.
const OVERLAP := 5.0
const POINTS_PER_PIECE := 24

@export var paths: MapPaths

const CELL := 64.0

var _sea := MeshInstance3D.new()
## Which pieces of river pass near each square of the map: Vector2i(river, point).
var _pieces: Dictionary[Vector2i, Array] = {}


func _ready() -> void:
	var ripples := _ripples()
	_sea.mesh = _sea_mesh()
	_sea.material_override = _material(ripples, false)
	_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sea)
	var river_material := _material(ripples, true)
	for river in paths.rivers:
		if not river["dry"]:
			_add_river(river, river_material)
	_list_pieces()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		_sea.position = Vector3(snappedf(camera.global_position.x, 64.0), 0.0, snappedf(camera.global_position.z, 64.0))


## The surface of the river at a position, or of the sea where there is no river. The
## ground can be higher, and then it is dry.
func height_at(place: Vector3) -> float:
	var here := Vector2(place.x, place.z)
	var height := World.SEA_LEVEL
	var closest := 0.0
	for piece: Vector2i in _pieces.get(Vector2i((here / CELL).floor()), []):
		var river := paths.rivers[piece.x]
		var from: Vector3 = river["points"][piece.y]
		var to: Vector3 = river["points"][piece.y + 1]
		var start := Vector2(from.x, from.z)
		var way := Vector2(to.x, to.z) - start
		var along := clampf((here - start).dot(way) / maxf(way.length_squared(), 0.001), 0.0, 1.0)
		var reach := lerpf(river["widths"][piece.y], river["widths"][piece.y + 1], along) + OVERLAP
		var gap := here.distance_to(start + way * along) - reach
		if gap < closest:
			closest = gap
			height = maxf(World.SEA_LEVEL, lerpf(from.y, to.y, along))
	return height


func _list_pieces() -> void:
	for i in paths.rivers.size():
		var river := paths.rivers[i]
		if river["dry"]:
			continue
		for k in river["points"].size() - 1:
			var from: Vector3 = river["points"][k]
			var to: Vector3 = river["points"][k + 1]
			var reach: float = maxf(river["widths"][k], river["widths"][k + 1]) + OVERLAP
			var area := Rect2(from.x, from.z, 0.0, 0.0).expand(Vector2(to.x, to.z)).grow(reach)
			var first := Vector2i((area.position / CELL).floor())
			var last := Vector2i((area.end / CELL).floor())
			for x in range(first.x, last.x + 1):
				for z in range(first.y, last.y + 1):
					_pieces.get_or_add(Vector2i(x, z), []).append(Vector2i(i, k))


func _material(ripples: Texture2D, river: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://modules/world/water.gdshader")
	material.set_shader_parameter("ripples", ripples)
	material.set_shader_parameter("river", river)
	if river:
		material.set_shader_parameter("clear_metres", 1.8)
		material.set_shader_parameter("deep", Color(0.08, 0.22, 0.22))
	return material


## Slopes of soft waves in red and green, and their height in blue.
func _ripples() -> Texture2D:
	const SIDE := 256
	var noise := FastNoiseLite.new()
	noise.frequency = 0.022
	noise.fractal_octaves = 3
	var waves := noise.get_seamless_image(SIDE, SIDE)
	var picture := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGB8)
	for y in SIDE:
		for x in SIDE:
			var here := waves.get_pixel(x, y).r
			var right := waves.get_pixel((x + 1) % SIDE, y).r
			var down := waves.get_pixel(x, (y + 1) % SIDE).r
			picture.set_pixel(x, y, Color(0.5 + (here - right) * 5.0, 0.5 + (here - down) * 5.0, here))
	picture.generate_mipmaps()
	return ImageTexture.create_from_image(picture)


## A disc with small triangles near the camera and huge ones at the horizon.
func _sea_mesh() -> ArrayMesh:
	const SPOKES := 48
	var rings: Array[float] = [0.0, 40.0, 150.0, 500.0, 1500.0, 4000.0, 9000.0, SEA_REACH]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for ring in rings.size():
		for spoke in SPOKES:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(cos(TAU * spoke / SPOKES), 0.0, sin(TAU * spoke / SPOKES)) * rings[ring])
	for ring in rings.size() - 1:
		for spoke in SPOKES:
			var next := (spoke + 1) % SPOKES
			var a := ring * SPOKES + spoke
			var b := ring * SPOKES + next
			var c := a + SPOKES
			var d := b + SPOKES
			for index: int in [a, c, d, a, d, b]:
				tool.add_index(index)
	return tool.commit()


func _add_river(river: Dictionary, material: Material) -> void:
	var points: PackedVector3Array = river["points"]
	var widths: PackedFloat32Array = river["widths"]
	var along := 0.0
	for start in range(0, points.size() - 1, POINTS_PER_PIECE):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var last := mini(start + POINTS_PER_PIECE, points.size() - 1)
		for i in range(start, last + 1):
			var way := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
			var side := Vector3(-way.z, 0.0, way.x).normalized()
			var reach := widths[i] + OVERLAP
			if i > start:
				along += points[i].distance_to(points[i - 1])
			# Three points across, so wide bends stay smooth.
			for across: float in [-1.0, 0.0, 1.0]:
				tool.set_normal(Vector3.UP)
				tool.set_uv(Vector2(across * reach, along))
				# Rivers end just under the sea, so the two never flicker.
				tool.add_vertex(points[i] + side * across * reach + Vector3.DOWN * (0.06 if points[i].y < 0.05 else 0.0))
		for i in last - start:
			for k in 2:
				var a := i * 3 + k
				for index: int in [a, a + 1, a + 4, a, a + 4, a + 3]:
					tool.add_index(index)
		var piece := MeshInstance3D.new()
		piece.mesh = tool.commit()
		piece.material_override = material
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.visibility_range_end = 6000.0
		add_child(piece)
