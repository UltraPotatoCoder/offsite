extends Node3D
## Shows the trees, bushes and rocks around the camera, and makes the near ones solid.
##
## The map holds over a million of them, so they come and go in square tiles: small tiles
## with real models close by, and large tiles with flat pictures out to 4 km. Worker
## threads read the tiles, and a few are added per frame, so moving fast stays smooth.

const NEAR_TILE := MapScatter.TILE
const FAR_TILE := 512.0
const DETAILED := 85.0 # full models up to here, in metres
const SIMPLE := 330.0 # simple models up to here, then pictures
## Bushes, reeds and flat stones have no picture. They grow in over the last part of the
## simple models' range.
const SMALL_GROW_IN := 0.35
const FAR := 4000.0
const SOLID := 170.0
## Frees tiles a little further out than it adds them, so walking along an edge is calm.
const KEEP := 1.15
const JOBS_AT_ONCE := 6
const UPLOAD_MICROSECONDS := 1800

@export var map: MapScatter

var _near: Dictionary[Vector2i, Dictionary] = {}
var _far: Dictionary[Vector2i, Dictionary] = {}
var _solid: Dictionary[Vector2i, RID] = {}
## Finished tiles from the worker threads, waiting to be shown.
var _ready_tiles: Array[Dictionary] = []
var _lock := Mutex.new()
var _jobs: Dictionary[int, bool] = {}
var _wanted: Array[Dictionary] = []
var _last_place := Vector3.INF
## How much of DETAILED and SIMPLE is used. See set_reach.
var _reach := 1.0
## The materials of the detailed and of the simple models.
var _materials: Array[Array] = [[], []]

var _models: Array[Array] = []
var _picture_mesh: QuadMesh
var _picture_material := ShaderMaterial.new()
var _shapes: Array[RID] = []


func _ready() -> void:
	for id in ScatterTypes.LIST.size():
		var pair: Array[Mesh] = []
		if id > 0:
			for level in 2:
				pair.append(_model(id, level))
		_models.append(pair)
		_shapes.append(_make_shape(ScatterTypes.LIST[id]))
	var material := _picture_material
	material.shader = preload("res://modules/art/foliage/impostor.gdshader")
	material.set_shader_parameter("pictures", preload("res://modules/art/foliage/far_trees.png"))
	material.set_shader_parameter("show_until", FAR)
	_picture_mesh = QuadMesh.new()
	_picture_mesh.material = material
	_set_ranges()


func _exit_tree() -> void:
	for job in _jobs:
		WorkerThreadPool.wait_for_task_completion(job)
	for tile in _near.values() + _far.values():
		_free_tile(tile)
	for body in _solid.values():
		PhysicsServer3D.free_rid(body)
	for shape in _shapes:
		if shape.is_valid():
			PhysicsServer3D.free_rid(shape)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var place := camera.global_position
	if place.distance_squared_to(_last_place) > 256.0:
		_last_place = place
		_choose_tiles(place)
	_finish_jobs()
	_start_jobs()
	_show_ready()


## True once everything around the camera is there. Used by the loading check.
func is_settled() -> bool:
	return _wanted.is_empty() and _jobs.is_empty() and _ready_tiles.is_empty()


## How far from the camera the models change to simpler ones and then to flat pictures, as a
## part of the normal distances. 1 is normal. What you bump into stays the same, so it can
## differ between players.
func set_reach(part: float) -> void:
	_reach = part
	_last_place = Vector3.INF
	_set_ranges()
	for tile: Dictionary in _near.values():
		for model: Dictionary in tile.get("models", []):
			_set_model_range(model)


func _set_ranges() -> void:
	for material: ShaderMaterial in _materials[0]:
		material.set_shader_parameter("show_until", DETAILED * _reach)
	for material: ShaderMaterial in _materials[1]:
		material.set_shader_parameter("show_from", DETAILED * _reach)
		material.set_shader_parameter("show_until", SIMPLE * _reach)
	_picture_material.set_shader_parameter("show_from", SIMPLE * _reach)


## A tile is a little larger than the models in it, so it shows from earlier until later.
func _set_model_range(model: Dictionary) -> void:
	var half: float = model["half"]
	var from := 0.0 if model["level"] == 0 else maxf(0.0, DETAILED * _reach * 0.9 - half)
	var until := (DETAILED if model["level"] == 0 else SIMPLE) * _reach * 1.1 + half
	RenderingServer.instance_geometry_set_visibility_range(model["instance"], from, until, 0.0, 0.0,
			RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)


# ---------------------------------------------------------------- which tiles

func _choose_tiles(place: Vector3) -> void:
	_drop_distant(_near, NEAR_TILE, SIMPLE * _reach * 1.1, place)
	_drop_distant(_far, FAR_TILE, FAR, place)
	for cell: Vector2i in _solid.keys():
		if _gap(cell, NEAR_TILE, place) > SOLID * KEEP:
			PhysicsServer3D.free_rid(_solid[cell])
			_solid.erase(cell)
	_wanted = _wanted.filter(func(job: Dictionary) -> bool:
		var tiles: Dictionary = _near if job["near"] else _far
		tiles.erase(job["cell"])
		return false)
	_want(_near, NEAR_TILE, SIMPLE * _reach * 1.1, place, true)
	_want(_far, FAR_TILE, FAR, place, false)
	_wanted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["gap"] > b["gap"])
	for cell in _cells_around(NEAR_TILE, SOLID, place):
		if not _solid.has(cell):
			_solid[cell] = _make_solid(cell)


func _want(tiles: Dictionary[Vector2i, Dictionary], size: float, reach: float, place: Vector3, near: bool) -> void:
	for cell in _cells_around(size, reach, place):
		if not tiles.has(cell):
			tiles[cell] = {}
			_wanted.append({ "cell": cell, "near": near, "gap": _gap(cell, size, place) * (1.0 if near else 1.5) })


func _drop_distant(tiles: Dictionary[Vector2i, Dictionary], size: float, reach: float, place: Vector3) -> void:
	for cell: Vector2i in tiles.keys():
		if _gap(cell, size, place) > reach * KEEP:
			_free_tile(tiles[cell])
			tiles.erase(cell)


func _cells_around(size: float, reach: float, place: Vector3) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var count := int(2.0 * MapScatter.HALF_MAP / size)
	var low := Vector2i(((Vector2(place.x, place.z) - Vector2(reach, reach)) / size).floor())
	var high := Vector2i(((Vector2(place.x, place.z) + Vector2(reach, reach)) / size).floor())
	for z in range(maxi(low.y, -count / 2), mini(high.y, count / 2 - 1) + 1):
		for x in range(maxi(low.x, -count / 2), mini(high.x, count / 2 - 1) + 1):
			if _gap(Vector2i(x, z), size, place) < reach:
				found.append(Vector2i(x, z))
	return found


## Metres from a place to the nearest edge of a tile.
func _gap(cell: Vector2i, size: float, place: Vector3) -> float:
	var middle := (Vector2(cell) + Vector2(0.5, 0.5)) * size
	var away := (Vector2(place.x, place.z) - middle).abs() - Vector2(size, size) / 2.0
	return away.max(Vector2.ZERO).length()


# ---------------------------------------------------------------- worker threads

func _start_jobs() -> void:
	while _jobs.size() < JOBS_AT_ONCE and not _wanted.is_empty():
		var job: Dictionary = _wanted.pop_back()
		_jobs[WorkerThreadPool.add_task(_read_tile.bind(job["cell"], job["near"]))] = true


func _finish_jobs() -> void:
	for job: int in _jobs.keys():
		if WorkerThreadPool.is_task_completed(job):
			WorkerThreadPool.wait_for_task_completion(job)
			_jobs.erase(job)


func _read_tile(cell: Vector2i, near: bool) -> void:
	var tile := { "cell": cell, "near": near }
	if near:
		tile["groups"] = _read_near(cell)
	else:
		tile["groups"] = _read_far(cell)
	_lock.lock()
	_ready_tiles.append(tile)
	_lock.unlock()


## One group per kind: { buffer, count, box }.
func _read_near(cell: Vector2i) -> Dictionary[int, Dictionary]:
	var groups: Dictionary[int, Dictionary] = {}
	var index := _index(cell)
	var origin := Vector2(cell) * NEAR_TILE
	for i in range(map.starts[index], map.starts[index + 1]):
		var at := i * MapScatter.BYTES
		var kind := map.items.decode_u8(at + 6)
		if not groups.has(kind):
			groups[kind] = { "buffer": PackedFloat32Array(), "low": INF, "high": -INF }
		var x := map.items.decode_u16(at)
		var z := map.items.decode_u16(at + 2)
		var y := MapScatter.LOWEST + map.items.decode_u16(at + 4) * MapScatter.HEIGHT_STEP
		var size := map.items.decode_u8(at + 7) * 3.0 / 256.0
		var turn := (x * 7 + z * 13) % 628 / 100.0
		var c := cos(turn) * size
		var s := sin(turn) * size
		var group := groups[kind]
		group["buffer"].append_array([
			c, 0.0, s, origin.x + x * NEAR_TILE / 65535.0,
			0.0, size, 0.0, y,
			-s, 0.0, c, origin.y + z * NEAR_TILE / 65535.0,
		])
		group["low"] = minf(group["low"], y)
		group["high"] = maxf(group["high"], y)
	return groups


func _read_far(cell: Vector2i) -> Dictionary[int, Dictionary]:
	var buffer := PackedFloat32Array()
	var low := INF
	var high := -INF
	var per_side := int(FAR_TILE / NEAR_TILE)
	for tz in per_side:
		for tx in per_side:
			var small := cell * per_side + Vector2i(tx, tz)
			var index := _index(small)
			var origin := Vector2(small) * NEAR_TILE
			for i in range(map.starts[index], map.starts[index + 1]):
				var at := i * MapScatter.BYTES
				var kind := map.items.decode_u8(at + 6)
				if not ScatterTypes.LIST[kind].has("far"):
					continue
				var size := map.items.decode_u8(at + 7) * 3.0 / 256.0
				if kind >= 12 and size < 1.3: # small rocks are not worth a picture
					continue
				var y := MapScatter.LOWEST + map.items.decode_u16(at + 4) * MapScatter.HEIGHT_STEP
				buffer.append_array([
					size, 0.0, 0.0, origin.x + map.items.decode_u16(at) * NEAR_TILE / 65535.0,
					0.0, size, 0.0, y,
					0.0, 0.0, size, origin.y + map.items.decode_u16(at + 2) * NEAR_TILE / 65535.0,
					kind - 1.0, ScatterTypes.LIST[kind]["picture"], 0.0, 0.0,
				])
				low = minf(low, y)
				high = maxf(high, y)
	if buffer.is_empty():
		return {}
	return { 0: { "buffer": buffer, "low": low, "high": high } }


func _index(cell: Vector2i) -> int:
	return (cell.y + MapScatter.TILES / 2) * MapScatter.TILES + cell.x + MapScatter.TILES / 2


# ---------------------------------------------------------------- showing them

func _show_ready() -> void:
	var start := Time.get_ticks_usec()
	while Time.get_ticks_usec() - start < UPLOAD_MICROSECONDS:
		_lock.lock()
		var tile: Dictionary = {} if _ready_tiles.is_empty() else _ready_tiles.pop_front()
		_lock.unlock()
		if tile.is_empty():
			return
		var tiles := _near if tile["near"] else _far
		# It may have moved out of reach while it was being read.
		if tiles.has(tile["cell"]):
			tiles[tile["cell"]] = _show_tile(tile)


func _show_tile(tile: Dictionary) -> Dictionary:
	var shown := { "instances": [], "multimeshes": [], "models": [] }
	var size := NEAR_TILE if tile["near"] else FAR_TILE
	var corner := Vector2(tile["cell"]) * size
	for kind: int in tile["groups"]:
		var group: Dictionary = tile["groups"][kind]
		var box := AABB(Vector3(corner.x - 6.0, group["low"] - 3.0, corner.y - 6.0),
				Vector3(size + 12.0, group["high"] - group["low"] + 24.0, size + 12.0))
		if not tile["near"]:
			_add(shown, _picture_mesh, group["buffer"], true, box, false)
			continue
		var small := not ScatterTypes.LIST[kind].has("far")
		for level in 2:
			var instance := _add(shown, _models[kind][level], group["buffer"], false, box, level == 0 or not small)
			var model := { "instance": instance, "level": level, "half": box.size.length() / 2.0 }
			_set_model_range(model)
			shown["models"].append(model)
	return shown


func _add(shown: Dictionary, mesh: Mesh, buffer: PackedFloat32Array, custom: bool, box: AABB,
		shadows: bool) -> RID:
	var multimesh := RenderingServer.multimesh_create()
	RenderingServer.multimesh_set_mesh(multimesh, mesh.get_rid())
	RenderingServer.multimesh_allocate_data(multimesh, buffer.size() / (16 if custom else 12),
			RenderingServer.MULTIMESH_TRANSFORM_3D, false, custom)
	RenderingServer.multimesh_set_buffer(multimesh, buffer)
	var instance := RenderingServer.instance_create2(multimesh, get_world_3d().scenario)
	RenderingServer.instance_set_custom_aabb(instance, box)
	if not shadows:
		RenderingServer.instance_geometry_set_cast_shadows_setting(instance, RenderingServer.SHADOW_CASTING_SETTING_OFF)
	shown["instances"].append(instance)
	shown["multimeshes"].append(multimesh)
	return instance


func _free_tile(tile: Dictionary) -> void:
	for rid: RID in tile.get("instances", []) + tile.get("multimeshes", []):
		RenderingServer.free_rid(rid)


## The model with its own materials, which know how far away they are drawn.
func _model(id: int, level: int) -> Mesh:
	var type := ScatterTypes.LIST[id]
	var mesh: ArrayMesh = load("res://modules/art/foliage/%s_%d.res" % [type["name"], level]).duplicate()
	var small := not type.has("far")
	for surface in mesh.get_surface_count():
		var material: ShaderMaterial = mesh.surface_get_material(surface).duplicate()
		_materials[level].append(material)
		if small and level == 1:
			material.set_shader_parameter("grow_in", SMALL_GROW_IN)
		mesh.surface_set_material(surface, material)
	return mesh


# ---------------------------------------------------------------- collisions

func _make_shape(type: Dictionary) -> RID:
	if type.has("post"):
		var post := PhysicsServer3D.cylinder_shape_create()
		PhysicsServer3D.shape_set_data(post, { "radius": type["post"].x, "height": type["post"].y })
		return post
	if type.has("rock"):
		# A box with its corners cut off, close enough to stand on and bump into.
		var half: Vector3 = type["rock"]
		var points := PackedVector3Array()
		for x: float in [-1.0, 1.0]:
			for y: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					points.append(half * Vector3(x, y * 0.5, z * 0.6))
					points.append(half * Vector3(x * 0.6, y * 0.5, z))
					points.append(half * Vector3(x * 0.55, y, z * 0.55))
		var rock := PhysicsServer3D.convex_polygon_shape_create()
		PhysicsServer3D.shape_set_data(rock, points)
		return rock
	return RID()


func _make_solid(cell: Vector2i) -> RID:
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_collision_layer(body, 1)
	PhysicsServer3D.body_set_collision_mask(body, 0)
	var index := _index(cell)
	var origin := Vector2(cell) * NEAR_TILE
	for i in range(map.starts[index], map.starts[index + 1]):
		var at := i * MapScatter.BYTES
		var kind := map.items.decode_u8(at + 6)
		if not _shapes[kind].is_valid():
			continue
		var x := map.items.decode_u16(at)
		var z := map.items.decode_u16(at + 2)
		var size := map.items.decode_u8(at + 7) * 3.0 / 256.0
		var type := ScatterTypes.LIST[kind]
		var up: float = type["post"].y / 2.0 if type.has("post") else type["rock"].y * 0.6
		var place := Vector3(origin.x + x * NEAR_TILE / 65535.0,
				MapScatter.LOWEST + map.items.decode_u16(at + 4) * MapScatter.HEIGHT_STEP + up * size,
				origin.y + z * NEAR_TILE / 65535.0)
		var turn := (x * 7 + z * 13) % 628 / 100.0
		PhysicsServer3D.body_add_shape(body, _shapes[kind],
				Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), place))
	PhysicsServer3D.body_set_space(body, get_world_3d().space)
	return body
