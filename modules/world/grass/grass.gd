extends Node3D
## Grass, flowers and ferns on the ground close to the camera. The graphics card places
## them, so nothing is stored. Based on the particle example that comes with Terrain3D.
##
## The ground is divided into fixed squares, with one emitter for each square around the
## camera. An emitter only moves when its square is out of sight, to one that comes into
## reach on the other side. So the grass you see never changes.

const GAP := 0.42 # metres between clumps
const ROWS := 36 # clumps along one side of a square
const SQUARE := GAP * ROWS
const SQUARES := 9 # squares along one side, an odd number
## Up to here all squares are always there, wherever the camera is in the middle one.
const REACH := SQUARE * (SQUARES / 2)

## Per ground texture, in the order of build_textures.gd: how thick it
## grows, how tall, and which pictures of the leaf atlas (first, how many).
const GROWTH: Array[Vector4] = [
	Vector4(0.95, 0.78, 10, 0), # grass
	Vector4(0.22, 0.62, 5, 0), # needles: ferns
	Vector4(0.10, 0.45, 10, 0), # dirt
	Vector4(0.05, 0.42, 10, 0), # rock
	Vector4(0.012, 0.50, 11, 0), # sand
	Vector4(0.02, 0.40, 11, 0), # red rock
	Vector4(0.30, 0.95, 6, 0), # mud: reeds
	Vector4(0.0, 0.0, 10, 0), # snow
	Vector4(0.05, 0.38, 10, 0), # asphalt
	Vector4(0.06, 0.40, 10, 0), # gravel
	Vector4(0.62, 0.66, 11, 0), # dry grass
	Vector4(0.42, 0.62, 10, 0), # rubble
]

@export var terrain: Terrain3D

var _emitters: Array[GPUParticles3D] = []
## Which square of the world each emitter covers.
var _squares: Array[Vector2i] = []
var _material := ShaderMaterial.new()


func _ready() -> void:
	_material.shader = preload("res://modules/world/grass/grass_place.gdshader")
	var growth := PackedFloat32Array()
	var heights := PackedFloat32Array()
	var pictures := PackedVector2Array()
	for kind in GROWTH:
		growth.append(kind.x)
		heights.append(kind.y)
		# On grass, a few clumps carry flowers.
		pictures.append(Vector2(kind.z, 3.0 if kind == GROWTH[0] else 1.0))
	_material.set_shader_parameter("growth", growth)
	_material.set_shader_parameter("heights", heights)
	_material.set_shader_parameter("pictures", pictures)
	_material.set_shader_parameter("rows", ROWS)
	_material.set_shader_parameter("gap", GAP)
	var mesh := _clump()
	for i in SQUARES * SQUARES:
		var emitter := GPUParticles3D.new()
		emitter.amount = ROWS * ROWS
		emitter.lifetime = 600.0
		emitter.explosiveness = 1.0
		emitter.fixed_fps = 1
		emitter.interpolate = false
		emitter.use_fixed_seed = true
		emitter.process_material = _material
		emitter.draw_pass_1 = mesh
		emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		emitter.custom_aabb = AABB(Vector3(-SQUARE / 2.0 - 1.0, -60.0, -SQUARE / 2.0 - 1.0), Vector3(SQUARE + 2.0, 1200.0, SQUARE + 2.0))
		add_child(emitter)
		_emitters.append(emitter)
		_squares.append(Vector2i.MAX)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or terrain == null:
		return
	var place := camera.global_position
	var ground := terrain.data.get_height(place)
	visible = not is_nan(ground) and place.y - ground < REACH
	if not visible:
		return
	var middle := Vector2i((Vector2(place.x, place.z) / SQUARE).round())
	var updated := false
	for x in range(middle.x - SQUARES / 2, middle.x + SQUARES / 2 + 1):
		for z in range(middle.y - SQUARES / 2, middle.y + SQUARES / 2 + 1):
			# Squares that stay in reach keep their emitter, because it depends only on x and z.
			var i := posmod(x, SQUARES) + posmod(z, SQUARES) * SQUARES
			if _squares[i] == Vector2i(x, z):
				continue
			if not updated:
				_update_maps()
				updated = true
			_squares[i] = Vector2i(x, z)
			_emitters[i].global_position = Vector3(x * SQUARE, 0.0, z * SQUARE)
			_emitters[i].restart(true)


func _update_maps() -> void:
	var rid := _material.get_rid()
	RenderingServer.material_set_param(rid, "_vertex_spacing", terrain.vertex_spacing)
	RenderingServer.material_set_param(rid, "_vertex_density", 1.0 / terrain.vertex_spacing)
	RenderingServer.material_set_param(rid, "_region_size", float(terrain.region_size))
	RenderingServer.material_set_param(rid, "_region_texel_size", 1.0 / terrain.region_size)
	RenderingServer.material_set_param(rid, "_region_map", terrain.data.get_region_map())
	RenderingServer.material_set_param(rid, "_height_maps", terrain.data.get_height_maps_rid())
	RenderingServer.material_set_param(rid, "_control_maps", terrain.data.get_control_maps_rid())
	RenderingServer.material_set_param(rid, "_color_maps", terrain.data.get_color_maps_rid())


## Three crossed cards, one metre wide and tall.
func _clump() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var side := Vector3(cos(PI * k / 3.0), 0.0, sin(PI * k / 3.0)) * 0.6
		var low := Vector3.DOWN * 0.06
		var corners := [low - side, Vector3.UP - side, Vector3.UP + side, low + side]
		var uvs := [Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			tool.set_uv(uvs[i])
			tool.set_normal(Vector3.UP)
			tool.add_vertex(corners[i])
	tool.index()
	var material := ShaderMaterial.new()
	material.shader = preload("res://modules/world/grass/grass.gdshader")
	material.set_shader_parameter("leaves", preload("res://modules/art/foliage/leaves.png"))
	material.set_shader_parameter("reach", REACH)
	tool.set_material(material)
	return tool.commit()
