class_name Foliage
extends Node3D
## Shows plants and rocks around the camera, and makes the near ones solid. It knows nothing
## about the ground: somebody else calls show_square, drop_square and move_by.
##
## All plants of one kind in a tile are drawn as copies of one model. Small tiles have real
## models close by, and large tiles have flat pictures further away. Every tile hangs from
## the corner of its square, so moving everything only moves the tiles.

const KINDS := "res://modules/foliage/kinds"
const NEAR_TILE := FoliageSquare.TILE
const FAR_TILE := 512.0
const SOLID := 170.0
## Frees tiles a little further out than it adds them, so moving along an edge is calm.
const KEEP := 1.15
const JOBS_AT_ONCE := 4
const SHOW_MICROSECONDS := 1000

enum { NEAR, FAR, HARD }

## The square files, named by column and row: "3_5.res".
@export_dir var folder := "res://modules/foliage/squares"

## What this node did in the last frame and how long it took, for measuring.
var did := ""
var did_ms := 0.0
var load_times := PackedFloat32Array()

var _kinds: Array[FoliageKind] = []
var _numbers: Dictionary[String, int] = {}
## For each kind its near and its simple model.
var _models: Array[Array] = []
## Kinds that share a sheet and distances share one set of copies.
var _sheets: Array[Dictionary] = []
var _sheet_of := PackedInt32Array()
var _reach := PackedFloat32Array([0.0, 0.0, SOLID])

## Where the corner of each square is now. A square without data yet has null in _squares.
var _corners: Dictionary[Vector2i, Vector3] = {}
var _squares: Dictionary[Vector2i, FoliageSquare] = {}
## The tiles of each ring, by square and tile: Vector4i(square x, square z, tile x, tile z).
var _tiles: Array[Dictionary] = [{}, {}, {}]
var _wanted: Array[Dictionary] = []
var _jobs: Dictionary[int, bool] = {}
var _lock := Mutex.new()
var _done: Array[Dictionary] = []
var _last_place := Vector3.INF


func _ready() -> void:
	# After the ground, which moves everything.
	process_priority = 110
	for file in ResourceLoader.list_directory(KINDS):
		_add_kind(file.get_basename(), load(KINDS.path_join(file)))


func _exit_tree() -> void:
	for job in _jobs:
		WorkerThreadPool.wait_for_task_completion(job)
	_jobs.clear()
	for ring in _tiles:
		for tile: Dictionary in ring.values():
			_free_tile(tile)
		ring.clear()


func _process(_delta: float) -> void:
	did = ""
	var started := Time.get_ticks_usec()
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var place := camera.global_position
	if place.distance_squared_to(_last_place) > 256.0:
		_last_place = place
		_choose_tiles(place)
	_finish_jobs()
	_start_jobs()
	_show_done()
	did_ms = (Time.get_ticks_usec() - started) / 1000.0


## Shows the plants of a file ("column, row") as the square with this address, with its corner here.
func show_square(square: Vector2i, file: Vector2i, corner: Vector3) -> void:
	_corners[square] = corner
	_squares[square] = null
	_jobs[WorkerThreadPool.add_task(_read_square.bind(square, file), false, "Read plants")] = true


func drop_square(square: Vector2i) -> void:
	_corners.erase(square)
	_squares.erase(square)
	_last_place = Vector3.INF


## Moves everything, when the whole world moves back to the middle.
func move_by(by: Vector3) -> void:
	for square in _corners:
		_corners[square] += by
	_last_place += by
	for ring in _tiles:
		for key: Vector4i in ring:
			var tile: Dictionary = ring[key]
			tile["corner"] += by
			var at := Transform3D(Basis.IDENTITY, tile["corner"])
			for instance: RID in tile.get("instances", []):
				RenderingServer.instance_set_transform(instance, at)
			if tile.has("body"):
				PhysicsServer3D.body_set_state(tile["body"], PhysicsServer3D.BODY_STATE_TRANSFORM, at)


func is_settled() -> bool:
	return _wanted.is_empty() and _jobs.is_empty() and _done.is_empty()


# ---------------------------------------------------------------- kinds

func _add_kind(kind_name: String, kind: FoliageKind) -> void:
	_numbers[kind_name] = _kinds.size()
	_kinds.append(kind)
	_models.append([_ranged(kind.near_model, 0.0, kind.near_until, 0.0),
			_ranged(kind.simple_model, kind.near_until, kind.simple_until, kind.grow_in)])
	_reach[NEAR] = maxf(_reach[NEAR], kind.simple_until * 1.1)
	if kind.sheet == null:
		_sheet_of.append(-1)
		return
	_reach[FAR] = maxf(_reach[FAR], kind.picture_until)
	var found := _sheets.find_custom(func(other: Dictionary) -> bool:
		return other["sheet"] == kind.sheet and other["from"] == kind.simple_until and other["until"] == kind.picture_until)
	if found < 0:
		found = _sheets.size()
		var look := ShaderMaterial.new()
		look.shader = _steady(preload("res://modules/art/foliage/impostor.gdshader"))
		look.set_shader_parameter("pictures", kind.sheet)
		look.set_shader_parameter("grid", float(kind.sheet_columns))
		look.set_shader_parameter("show_from", kind.simple_until)
		look.set_shader_parameter("show_until", kind.picture_until)
		var card := QuadMesh.new()
		card.material = look
		_sheets.append({ "sheet": kind.sheet, "from": kind.simple_until, "until": kind.picture_until, "model": card })
	_sheet_of.append(found)


## The model with its own materials, which know how far away they are drawn.
func _ranged(model: Mesh, from: float, until: float, grow_in: float) -> Mesh:
	var mesh: Mesh = model.duplicate()
	for surface in mesh.get_surface_count():
		var material: ShaderMaterial = mesh.surface_get_material(surface).duplicate()
		material.shader = _steady(material.shader)
		material.set_shader_parameter("show_from", from)
		material.set_shader_parameter("show_until", until)
		material.set_shader_parameter("grow_in", grow_in)
		mesh.surface_set_material(surface, material)
	return mesh


var _steady_shaders: Dictionary[Shader, Shader] = {}

## The art shaders pick a colour, a size and a moment in the wind from the place in the
## world, so everything would change when the world moves. This uses the place in the square.
func _steady(shader: Shader) -> Shader:
	if not _steady_shaders.has(shader):
		var copy := Shader.new()
		copy.code = shader.code \
				.replace("res://modules/art/draw_range.gdshaderinc", "res://modules/foliage/steady_range.gdshaderinc") \
				.replace("floor(origin.xz * 4.0)", "floor(steady(origin).xz * 4.0)") \
				.replace("wind_push(origin.xz", "wind_push(steady(origin).xz") \
				.replace("place.x * 1.7", "steady(place).x * 1.7").replace("place.z * 1.3", "steady(place).z * 1.3").replace("place.z * 1.9", "steady(place).z * 1.9") \
				.replace("fract(origin.x * 3.7)", "fract(steady(origin).x * 3.7)") \
				.replace("fract(MODEL_MATRIX[3].xyz * 0.137)", "fract(steady(MODEL_MATRIX[3].xyz) * 0.137)")
		_steady_shaders[shader] = copy
	return _steady_shaders[shader]


# ---------------------------------------------------------------- which tiles

func _choose_tiles(place: Vector3) -> void:
	for ring in _tiles.size():
		var size := _size(ring)
		for key: Vector4i in _tiles[ring].keys():
			var square := Vector2i(key.x, key.y)
			if not _squares.has(square) or _gap(_tiles[ring][key]["corner"], key, size, place) > _reach[ring] * KEEP:
				_free_tile(_tiles[ring][key])
				_tiles[ring].erase(key)
	for job in _wanted:
		_tiles[job["ring"]].erase(job["key"])
	_wanted.clear()
	for square in _squares:
		if _squares[square] == null:
			continue
		for ring in _tiles.size():
			_want(ring, square, place)
	_wanted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["gap"] > b["gap"])


func _want(ring: int, square: Vector2i, place: Vector3) -> void:
	var size := _size(ring)
	var corner := _corners[square]
	var middle := Vector2(place.x - corner.x, place.z - corner.z)
	var count := int(FoliageSquare.SIZE / size)
	var low := Vector2i(((middle - Vector2.ONE * _reach[ring]) / size).floor()).clampi(0, count)
	var high := Vector2i(((middle + Vector2.ONE * _reach[ring]) / size).floor()).clampi(-1, count - 1)
	for z in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			var key := Vector4i(square.x, square.y, x, z)
			if _tiles[ring].has(key):
				continue
			var gap := _gap(corner, key, size, place)
			if gap < _reach[ring]:
				_tiles[ring][key] = { "corner": corner }
				_wanted.append({ "ring": ring, "key": key, "gap": gap * (1.5 if ring == FAR else 1.0) })


func _size(ring: int) -> float:
	return FAR_TILE if ring == FAR else NEAR_TILE


## Metres from a place to the nearest edge of a tile.
func _gap(corner: Vector3, key: Vector4i, size: float, place: Vector3) -> float:
	var middle := Vector2(corner.x, corner.z) + (Vector2(key.z, key.w) + Vector2(0.5, 0.5)) * size
	var away := (Vector2(place.x, place.z) - middle).abs() - Vector2(size, size) / 2.0
	return away.max(Vector2.ZERO).length()


# ---------------------------------------------------------------- worker threads

func _start_jobs() -> void:
	while _jobs.size() < JOBS_AT_ONCE and not _wanted.is_empty():
		var job: Dictionary = _wanted.pop_back()
		var key: Vector4i = job["key"]
		var data := _squares[Vector2i(key.x, key.y)]
		_jobs[WorkerThreadPool.add_task(_read_tile.bind(data, job["ring"], key), false, "Read a tile of plants")] = true


func _finish_jobs() -> void:
	for job: int in _jobs.keys():
		if WorkerThreadPool.is_task_completed(job):
			WorkerThreadPool.wait_for_task_completion(job)
			_jobs.erase(job)


func _read_square(square: Vector2i, file: Vector2i) -> void:
	var started := Time.get_ticks_usec()
	var data: FoliageSquare = ResourceLoader.load("%s/%d_%d.res" % [folder, file.x, file.y])
	_lock.lock()
	_done.append({ "square": square, "data": data })
	load_times.append((Time.get_ticks_usec() - started) / 1000.0)
	_lock.unlock()


func _read_tile(data: FoliageSquare, ring: int, key: Vector4i) -> void:
	var numbers := PackedInt32Array()
	for kind_name in data.kinds:
		numbers.append(_numbers.get(kind_name, -1))
	var groups: Dictionary[int, Dictionary] = {}
	var per_side := int(_size(ring) / NEAR_TILE)
	for z in per_side:
		for x in per_side:
			_read_items(data, numbers, ring, Vector2i(key.z, key.w) * per_side + Vector2i(x, z), groups)
	_lock.lock()
	_done.append({ "ring": ring, "key": key, "groups": groups })
	_lock.unlock()


## Adds the items of one small tile to one group per kind, or per sheet for the pictures:
## { buffer, low, high }. For solid ones it is { shapes }.
func _read_items(data: FoliageSquare, numbers: PackedInt32Array, ring: int, tile: Vector2i, groups: Dictionary[int, Dictionary]) -> void:
	var index := tile.y * FoliageSquare.TILES + tile.x
	var from := Vector2(tile) * NEAR_TILE
	for i in range(data.starts[index], data.starts[index + 1]):
		var at := i * FoliageSquare.BYTES
		var number := numbers[data.items.decode_u8(at + 6)]
		if number < 0:
			continue
		var kind := _kinds[number]
		var size := data.items.decode_u8(at + 7) * FoliageSquare.SIZE_STEP
		var group_of := number
		if ring == FAR:
			group_of = _sheet_of[number]
			if group_of < 0 or size < kind.picture_from_size:
				continue
		elif ring == HARD and kind.shape == null:
			continue
		if not groups.has(group_of):
			groups[group_of] = { "buffer": PackedFloat32Array(), "low": INF, "high": -INF, "places": [] }
		var group := groups[group_of]
		var step_x := data.items.decode_u16(at)
		var step_z := data.items.decode_u16(at + 2)
		var x := from.x + step_x * NEAR_TILE / 65535.0
		var y := FoliageSquare.LOWEST + data.items.decode_u16(at + 4) * FoliageSquare.HEIGHT_STEP
		var z := from.y + step_z * NEAR_TILE / 65535.0
		var turn := (step_x * 7 + step_z * 13) % 628 / 100.0
		if ring == HARD:
			group["places"].append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size),
					Vector3(x, y + kind.shape_up * size, z)))
			continue
		if ring == FAR:
			group["buffer"].append_array([size, 0.0, 0.0, x, 0.0, size, 0.0, y, 0.0, 0.0, size, z,
					kind.picture, kind.picture_width, 0.0, 0.0])
		else:
			var c := cos(turn) * size
			var s := sin(turn) * size
			group["buffer"].append_array([c, 0.0, s, x, 0.0, size, 0.0, y, -s, 0.0, c, z])
		group["low"] = minf(group["low"], y)
		group["high"] = maxf(group["high"], y)


# ---------------------------------------------------------------- showing them

func _show_done() -> void:
	var started := Time.get_ticks_usec()
	var count := 0
	while Time.get_ticks_usec() - started < SHOW_MICROSECONDS:
		_lock.lock()
		var found: Dictionary = {} if _done.is_empty() else _done.pop_front()
		_lock.unlock()
		if found.is_empty():
			break
		if found.has("square"):
			if _squares.has(found["square"]):
				_squares[found["square"]] = found["data"]
				_last_place = Vector3.INF
			continue
		# It may have dropped out of reach while it was being read.
		if _tiles[found["ring"]].has(found["key"]):
			_show_tile(_tiles[found["ring"]][found["key"]], found["ring"], found["key"], found["groups"])
			count += 1
	if count > 0:
		did = "%d plant tiles, " % count


func _show_tile(tile: Dictionary, ring: int, key: Vector4i, groups: Dictionary) -> void:
	tile["instances"] = []
	tile["copies"] = []
	if ring == HARD:
		_show_solid(tile, groups)
		return
	var size := _size(ring)
	for number: int in groups:
		var group: Dictionary = groups[number]
		var box := AABB(Vector3(key.z * size - 6.0, group["low"] - 3.0, key.w * size - 6.0),
				Vector3(size + 12.0, group["high"] - group["low"] + 24.0, size + 12.0))
		if ring == FAR:
			_add(tile, _sheets[number]["model"], group["buffer"], true, box, 0.0, 0.0, false)
			continue
		var kind := _kinds[number]
		var reach := box.size.length() / 2.0
		_add(tile, _models[number][0], group["buffer"], false, box, 0.0, kind.near_until * 1.1 + reach, true)
		_add(tile, _models[number][1], group["buffer"], false, box, maxf(0.0, kind.near_until * 0.9 - reach),
				kind.simple_until * 1.1 + reach, kind.sheet != null)


func _add(tile: Dictionary, model: Mesh, buffer: PackedFloat32Array, custom: bool, box: AABB,
		from: float, until: float, shadows: bool) -> void:
	var copies := RenderingServer.multimesh_create()
	RenderingServer.multimesh_set_mesh(copies, model.get_rid())
	RenderingServer.multimesh_allocate_data(copies, buffer.size() / (16 if custom else 12),
			RenderingServer.MULTIMESH_TRANSFORM_3D, false, custom)
	RenderingServer.multimesh_set_buffer(copies, buffer)
	var instance := RenderingServer.instance_create2(copies, get_world_3d().scenario)
	RenderingServer.instance_set_transform(instance, Transform3D(Basis.IDENTITY, tile["corner"]))
	RenderingServer.instance_set_custom_aabb(instance, box)
	if until > 0.0:
		RenderingServer.instance_geometry_set_visibility_range(instance, from, until, 0.0, 0.0,
				RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
	if not shadows:
		RenderingServer.instance_geometry_set_cast_shadows_setting(instance, RenderingServer.SHADOW_CASTING_SETTING_OFF)
	tile["instances"].append(instance)
	tile["copies"].append(copies)


func _show_solid(tile: Dictionary, groups: Dictionary) -> void:
	if groups.is_empty():
		return
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_collision_layer(body, 1)
	PhysicsServer3D.body_set_collision_mask(body, 0)
	for number: int in groups:
		var shape := _kinds[number].shape.get_rid()
		for place: Transform3D in groups[number]["places"]:
			PhysicsServer3D.body_add_shape(body, shape, place)
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, tile["corner"]))
	PhysicsServer3D.body_set_space(body, get_world_3d().space)
	tile["body"] = body


func _free_tile(tile: Dictionary) -> void:
	for rid: RID in tile.get("instances", []) + tile.get("copies", []):
		RenderingServer.free_rid(rid)
	if tile.has("body"):
		PhysicsServer3D.free_rid(tile["body"])
