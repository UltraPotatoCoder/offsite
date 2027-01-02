extends Node3D
## Grass, flowers and ferns on the ground around the camera. The graphics card places
## them, so nothing is stored. Based on the particle example that comes with Terrain3D.
##
## The ground is divided into fixed squares, with one emitter for each square around the
## camera. An emitter only moves when its square is out of sight, to one that comes into
## reach on the other side. So the grass you see never changes.
##
## Far grass needs fewer clumps, so there are layers. Each one has squares twice as large as
## the one before, with as many clumps, and goes twice as far.

const GAP := 0.42 # metres between clumps
const ROWS := 52 # clumps along one side of a square
const SQUARE := GAP * ROWS
const SQUARES := 11 # squares along one side, an odd number
const LAYERS := 2
## Up to here all squares of the first layer are always there, wherever the camera is in the
## middle one.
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

## The average colour of each of those textures, as light and not as sRGB.
const GROUND: PackedVector3Array = [
	Vector3(0.115, 0.221, 0.030), Vector3(0.046, 0.038, 0.014), Vector3(0.233, 0.170, 0.095),
	Vector3(0.248, 0.260, 0.224), Vector3(0.688, 0.468, 0.204), Vector3(0.487, 0.169, 0.064),
	Vector3(0.093, 0.066, 0.034), Vector3(0.823, 0.877, 0.926), Vector3(0.133, 0.139, 0.129),
	Vector3(0.213, 0.194, 0.156), Vector3(0.335, 0.241, 0.068), Vector3(0.204, 0.217, 0.149),
]

@export var terrain: Terrain3D

## How many squares along one side and how many layers are in use. See set_reach.
var _side := SQUARES
var _layers := LAYERS
var _mesh: ArrayMesh
var _emitters: Array[GPUParticles3D] = []
## Which square of the world each emitter covers.
var _squares: Array[Vector2i] = []
## One for each layer.
var _materials: Array[ShaderMaterial] = []
var _look := ShaderMaterial.new()


func _ready() -> void:
	var growth := PackedFloat32Array()
	var heights := PackedFloat32Array()
	var pictures := PackedVector2Array()
	for kind in GROWTH:
		growth.append(kind.x)
		heights.append(kind.y)
		# On grass, a few clumps carry flowers.
		pictures.append(Vector2(kind.z, 3.0 if kind == GROWTH[0] else 1.0))
	_mesh = _clump()
	for layer in LAYERS:
		var material := ShaderMaterial.new()
		material.shader = preload("res://modules/world/grass/grass_place.gdshader")
		material.set_shader_parameter("growth", growth)
		material.set_shader_parameter("heights", heights)
		material.set_shader_parameter("pictures", pictures)
		material.set_shader_parameter("rows", ROWS)
		material.set_shader_parameter("gap", GAP)
		material.set_shader_parameter("layer", layer)
		material.set_shader_parameter("last_layer", LAYERS - 1)
		material.set_shader_parameter("reach", REACH * (1 << layer))
		_materials.append(material)
	_add_emitters()


## How far the grass goes, as a part of the normal distance. 1 is normal, half of it takes
## only the near layer, and with 0 there is no grass.
func set_reach(part: float) -> void:
	_layers = 0 if part <= 0.0 else 1 if part <= 0.5 else LAYERS
	_side = SQUARES if part > 0.5 else 2 * maxi(1, roundi(part * 2.0 * REACH / SQUARE)) + 1
	for emitter in _emitters:
		emitter.queue_free()
	_emitters.clear()
	_squares.clear()
	for layer in _layers:
		_materials[layer].set_shader_parameter("last_layer", _layers - 1)
		_materials[layer].set_shader_parameter("reach", SQUARE * (_side / 2) * (1 << layer))
	_add_emitters()


func _add_emitters() -> void:
	for layer in _layers:
		var size := (SQUARE + 2.0) * (1 << layer)
		for i in _side * _side:
			var emitter := GPUParticles3D.new()
			emitter.amount = ROWS * ROWS
			emitter.lifetime = 600.0
			emitter.explosiveness = 1.0
			emitter.fixed_fps = 1
			emitter.interpolate = false
			emitter.use_fixed_seed = true
			emitter.process_material = _materials[layer]
			emitter.draw_pass_1 = _mesh
			emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			emitter.custom_aabb = AABB(Vector3(-size / 2.0, -60.0, -size / 2.0), Vector3(size, 1200.0, size))
			add_child(emitter)
			_emitters.append(emitter)
			_squares.append(Vector2i.MAX)


## Nothing grows on these floors. See World.keep_grass_out.
func keep_out(floors: Array[Dictionary]) -> void:
	var places := PackedVector4Array()
	var sizes := PackedVector2Array()
	for floor_ in floors:
		var place: Transform3D = floor_["place"]
		places.append(Vector4(place.origin.x, place.origin.z, place.basis.x.x, place.basis.x.z))
		sizes.append(floor_["size"] / 2.0)
	# The shader has room for 16.
	places.resize(16)
	sizes.resize(16)
	for material in _materials:
		material.set_shader_parameter("floors", places)
		material.set_shader_parameter("floor_sizes", sizes)
		material.set_shader_parameter("floor_count", mini(floors.size(), 16))


## Makes the grass lie down where [param picture] is white. [param area] is the middle of
## the picture in the world, x and z, and then its width in metres.
func press_down(picture: Texture2D, area: Vector3) -> void:
	_look.set_shader_parameter("pressed", picture)
	_look.set_shader_parameter("pressed_area", area)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or terrain == null or _layers == 0:
		return
	var place := camera.global_position
	var ground := terrain.data.get_height(place)
	visible = not is_nan(ground) and place.y - ground < SQUARE * (_side / 2) * (1 << (_layers - 1))
	if not visible:
		return
	for layer in _layers:
		_cover(layer, Vector2(place.x, place.z))


## Moves the emitters of squares that are out of reach to the ones that came into reach.
func _cover(layer: int, place: Vector2) -> void:
	var size := SQUARE * (1 << layer)
	var middle := Vector2i((place / size).round())
	var updated := false
	for x in range(middle.x - _side / 2, middle.x + _side / 2 + 1):
		for z in range(middle.y - _side / 2, middle.y + _side / 2 + 1):
			# Squares that stay in reach keep their emitter, because it depends only on x and z.
			var i := posmod(x, _side) + (posmod(z, _side) + layer * _side) * _side
			if _squares[i] == Vector2i(x, z):
				continue
			if not updated:
				_update_maps(_materials[layer].get_rid())
				updated = true
			_squares[i] = Vector2i(x, z)
			_emitters[i].global_position = Vector3(x * size, 0.0, z * size)
			_emitters[i].restart(true)


func _update_maps(rid: RID) -> void:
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
	_look.shader = preload("res://modules/world/grass/grass.gdshader")
	_look.set_shader_parameter("leaves", preload("res://modules/art/foliage/leaves.png"))
	_look.set_shader_parameter("ground", GROUND)
	tool.set_material(_look)
	return tool.commit()
