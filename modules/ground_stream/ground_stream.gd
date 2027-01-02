class_name GroundStream
extends Node3D
## Shows only the squares of ground around the camera, out of a world of any size.
##
## Every square has an address in the world, a whole number each way, which never changes.
## What is drawn stays close to 0, 0, 0: when the camera gets too far from there, everything
## moves back by whole squares and moved_back tells the rest of the game to do the same.
##
## Terrain3D draws the ground, but rebuilding its own texture arrays takes 300 ms or more.
## So this node has its own arrays with one layer for each square of the window. A new square
## is written over the layer of one that dropped out, one picture per frame, and the arrays
## never change size. Terrain3D itself only gets the nine squares around the camera, for
## heights and solid ground. Nothing here ever saves or deletes a region file.

## A square is there, with its heights.
signal square_shown(square: Vector2i)
signal square_dropped(square: Vector2i)
## Everything in the scene has to move by this much, in this same frame.
signal moved_back(by: Vector3)

const SQUARE := 2048.0
const POINTS := 1024
const SPACING := 2.0
const MAP_SQUARES := 32 # along one side of Terrain3D's own list of regions
## How far past the edge of the middle square the camera goes before the window follows, so
## that riding along an edge does not load the same squares again and again.
const CALM := 128.0
const JOBS_AT_ONCE := 2
## Pictures of a square, in the order Terrain3D keeps them: heights, control and colour.
const PICTURES := 3
const NAMES: Array[String] = ["_height_maps", "_control_maps", "_color_maps"]

@export_dir var folder := "res://modules/world/data/terrain"
@export var assets: Terrain3DAssets
@export var material: Terrain3DMaterial
## Squares along one side of the world. A square without a file is open sea and stays empty.
@export var world_squares := 49
## The files are used again and again, this many each way.
@export var files_across := 8
## Squares along one side of the window, an odd number.
@export_range(3, 15, 2) var window := 7
## Which file the square at 0, 0 of the world uses.
@export var files_from := Vector2i.ZERO
## Off for a world of at most 32 squares: then everything stays in place, with the middle at 0, 0.
@export var moves_back := true

var terrain := Terrain3D.new()
## The body that gets solid ground around it. Without one it is the camera.
var solid_around: Node3D:
	set(value):
		solid_around = value
		terrain.collision_target = value if value != null else _focus
## The address of the square that is drawn from 0, 0 to SQUARE, SQUARE.
var origin := Vector2i.ZERO
## What this node did in the last frame and how long it took, for measuring.
var did := ""
var did_ms := 0.0
## Milliseconds a worker thread needed for each square so far.
var load_times := PackedFloat32Array()

var _focus := Marker3D.new()
var _middle := Vector2i.MAX
## Squares on the graphics card, and those of them that Terrain3D has too.
var _shown: Dictionary[Vector2i, Terrain3DRegion] = {}
var _solid: Dictionary[Vector2i, Terrain3DRegion] = {}
var _wanted: Array[Vector2i] = []
var _jobs: Dictionary[Vector2i, int] = {}
var _lock := Mutex.new()
var _loaded: Array[Dictionary] = []
## The square that is being written, and how many of its pictures are done.
var _writing: Dictionary = {}
var _written := 0
## The texture arrays: on the graphics card, and as the renderer knows them.
var _arrays: Array[RID] = []
var _textures: Array[RID] = []
var _card_map := PackedInt32Array()
## Without a window there is no graphics card: then there is only the ground itself.
var _has_card := RenderingServer.get_rendering_device() != null
## Heights of files that were asked for while they were not around the camera, newest last.
var _far: Dictionary[Vector2i, Image] = {}


func _ready() -> void:
	# After whatever moves the camera.
	process_priority = 100
	add_child(_focus)
	terrain.mesh_lods = 8
	terrain.tessellation_level = 6
	terrain.cull_margin = 400.0
	terrain.material = material.duplicate()
	terrain.assets = assets
	terrain.clipmap_target = _focus
	terrain.collision_target = solid_around if solid_around != null else _focus
	add_child(terrain)
	# Only now: before it is in the tree, Terrain3D ignores the size.
	terrain.vertex_spacing = SPACING
	terrain.region_size = POINTS
	if _has_card:
		_patch_shaders()
		_make_arrays()
		_tell_card()


func _exit_tree() -> void:
	for job: int in _jobs.values():
		WorkerThreadPool.wait_for_task_completion(job)
	_jobs.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for texture in _textures:
			RenderingServer.free_rid(texture)
		for array in _arrays:
			RenderingServer.get_rendering_device().free_rid(array)


func _process(_delta: float) -> void:
	did = ""
	var started := Time.get_ticks_usec()
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var here := _square_at(camera.global_position)
	if moves_back and maxi(absi(here.x), absi(here.y)) > 1:
		_move_back(here)
	_focus.global_position = camera.global_position
	_follow(camera.global_position)
	_finish_jobs()
	_write_one()
	_start_jobs()
	did_ms = (Time.get_ticks_usec() - started) / 1000.0


## The height of the ground near the camera, or NAN where it is not loaded.
func ground_height(place: Vector3) -> float:
	return terrain.data.get_height(place)


## The height anywhere in the world. Far from the camera it reads the file, which stops the
## game for about 40 ms the first time. So only for a jump, a start or a parked bike.
func height_anywhere(place: Vector3) -> float:
	var near := terrain.data.get_height(place)
	if not is_nan(near):
		return near
	var square := world_square(place)
	if mini(square.x, square.y) < 0 or maxi(square.x, square.y) >= world_squares:
		return NAN
	var file := file_square(square)
	if not _far.has(file):
		if not ResourceLoader.exists(_path_of(file)):
			return NAN
		if _far.size() >= 4:
			_far.erase(_far.keys()[0])
		var region: Terrain3DRegion = ResourceLoader.load(_path_of(file))
		_far[file] = region.get_maps()[0]
	# Heights are on the corners of the cells, and the last ones are in the next file: those few
	# metres take the nearest row instead.
	var at := (place - corner_of(square)) / SPACING
	var cell := Vector2i(floori(at.x), floori(at.z))
	var part := Vector2(at.x - cell.x, at.z - cell.y)
	var heights := _far[file]
	var found: Array[float] = []
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		found.append(heights.get_pixelv((cell + corner).clampi(0, POINTS - 1)).r)
	return lerpf(lerpf(found[0], found[1], part.x), lerpf(found[2], found[3], part.x), part.y)


## The pictures on the graphics card, for others who read the ground there, such as the grass.
func card_maps() -> Dictionary:
	return { "map": _card_map, "heights": _textures[0], "control": _textures[1], "colour": _textures[2] } if _has_card else {}


func _path_of(file: Vector2i) -> String:
	return folder.path_join(Terrain3DUtil.location_to_filename(file - Vector2i(files_across, files_across) / 2))


## The square a place is in, and the metres from that square's corner.
func world_square(place: Vector3) -> Vector2i:
	return origin + _square_at(place)


func corner_of(square: Vector2i) -> Vector3:
	var local := Vector2(square - origin) * SQUARE
	return Vector3(local.x, 0.0, local.y)


## Which of the files a square uses, from 0, 0 to files_across - 1.
func file_square(square: Vector2i) -> Vector2i:
	return Vector2i(posmod(square.x + files_from.x, files_across), posmod(square.y + files_from.y, files_across))


func is_settled() -> bool:
	return _middle != Vector2i.MAX and _wanted.is_empty() and _jobs.is_empty() and _loaded.is_empty() and _writing.is_empty()


func shown_count() -> int:
	return _shown.size()


## Bytes the arrays take on the graphics card.
func card_bytes() -> int:
	return window * window * (4 * 1048576 * 2 + 5592404)


# ---------------------------------------------------------------- which squares

func _square_at(place: Vector3) -> Vector2i:
	return Vector2i((Vector2(place.x, place.z) / SQUARE).floor())


func _follow(place: Vector3) -> void:
	var local := corner_of(_middle) if _middle != Vector2i.MAX else Vector3.INF
	var within := Vector2(place.x - local.x, place.z - local.z)
	if _middle == Vector2i.MAX or within.x < -CALM or within.y < -CALM or within.x > SQUARE + CALM or within.y > SQUARE + CALM:
		_middle = world_square(place)
		_choose()
		did += "new window, "
	# Terrain3D's own copy, one square per frame.
	var here := world_square(place)
	for square: Vector2i in _solid.keys():
		if _steps(square, here) > 1:
			terrain.data.remove_region(_solid[square], false)
			_solid.erase(square)
	for square in _shown:
		if _steps(square, here) <= 1 and not _solid.has(square):
			_make_solid(square)
			break


func _choose() -> void:
	var reach := window / 2
	for square: Vector2i in _shown.keys():
		if _steps(square, _middle) > reach:
			_shown.erase(square)
			square_dropped.emit(square)
	if not _writing.is_empty() and _steps(_writing["square"], _middle) > reach:
		_writing = {}
	_tell_card()
	_wanted.clear()
	for z in range(_middle.y - reach, _middle.y + reach + 1):
		for x in range(_middle.x - reach, _middle.x + reach + 1):
			var square := Vector2i(x, z)
			if x < 0 or z < 0 or x >= world_squares or z >= world_squares:
				continue
			if not _shown.has(square) and not _is_coming(square) and ResourceLoader.exists(_path_of(file_square(square))):
				_wanted.append(square)
	_wanted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a - _middle).length_squared() > (b - _middle).length_squared())


## True while a square is being read, waits to be written or is being written.
func _is_coming(square: Vector2i) -> bool:
	if _jobs.has(square) or _writing.get("square") == square:
		return true
	_lock.lock()
	var waiting := _loaded.any(func(found: Dictionary) -> bool: return found["square"] == square)
	_lock.unlock()
	return waiting


func _steps(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func _make_solid(square: Vector2i, tell := true) -> void:
	var region := _shown[square]
	region.location = square - origin
	region.deleted = false
	terrain.data.add_region(region, false)
	_solid[square] = region
	# After a jump the body is there before its ground. Terrain3D only makes ground solid when
	# the body moves, so tell it that there is something new.
	var body := terrain.collision_target
	if tell and is_instance_valid(body) and body.is_inside_tree():
		var away := (Vector2(body.global_position.x, body.global_position.z) - (Vector2(region.location) + Vector2(0.5, 0.5)) * SQUARE).abs()
		if maxf(away.x, away.y) < SQUARE / 2.0 + 100.0:
			terrain.collision.update(Vector2i(2147483647, 2147483647), true)
			did += "solid again, "


## Puts the square with the camera back at 0, 0. Nothing is loaded or built again for this.
func _move_back(here: Vector2i) -> void:
	var by := Vector3(-here.x * SQUARE, 0.0, -here.y * SQUARE)
	origin += here
	moved_back.emit(by)
	var again := _solid.keys()
	for square: Vector2i in again:
		terrain.data.remove_region(_solid[square], false)
	_solid.clear()
	for square: Vector2i in again:
		_make_solid(square, false)
	_focus.global_position += by
	terrain.snap()
	_tell_card()
	terrain.collision.update(Vector2i(2147483647, 2147483647), true)
	did += "moved back, "


# ---------------------------------------------------------------- loading

func _start_jobs() -> void:
	while _jobs.size() < JOBS_AT_ONCE and not _wanted.is_empty():
		var square: Vector2i = _wanted.pop_back()
		_jobs[square] = WorkerThreadPool.add_task(_read.bind(square), false, "Read ground")


func _finish_jobs() -> void:
	for square: Vector2i in _jobs.keys():
		if WorkerThreadPool.is_task_completed(_jobs[square]):
			WorkerThreadPool.wait_for_task_completion(_jobs[square])
			_jobs.erase(square)


func _read(square: Vector2i) -> void:
	var started := Time.get_ticks_usec()
	var path := _path_of(file_square(square))
	# The normal way, with the cache: with CACHE_MODE_IGNORE, Godot 4.8 fails to read a file a
	# second time on a worker thread. A region leaves the cache by itself when its square drops out.
	var region: Terrain3DRegion = ResourceLoader.load(path)
	var pictures: Array[PackedByteArray] = []
	for picture: Image in region.get_maps():
		pictures.append(picture.get_data())
	_lock.lock()
	_loaded.append({ "square": square, "region": region, "pictures": pictures })
	load_times.append((Time.get_ticks_usec() - started) / 1000.0)
	_lock.unlock()


## Writes one picture of one square to the graphics card, and shows the square once it has all.
func _write_one() -> void:
	if _writing.is_empty():
		_lock.lock()
		_writing = {} if _loaded.is_empty() else _loaded.pop_front()
		_lock.unlock()
		_written = 0
		# It may have dropped out of the window while it was being read.
		if not _writing.is_empty() and _steps(_writing["square"], _middle) > window / 2:
			_writing = {}
		if _writing.is_empty():
			return
	var square: Vector2i = _writing["square"]
	if _has_card:
		RenderingServer.get_rendering_device().texture_update(_arrays[_written], _layer(square), _writing["pictures"][_written])
	did += "wrote %s, " % NAMES[_written]
	_written += 1
	if _written == PICTURES:
		_shown[square] = _writing["region"]
		_writing = {}
		_tell_card()
		# The relief close by is drawn once for each place, maybe before this ground was there.
		if _steps(square, origin + _square_at(_focus.global_position)) <= 1:
			terrain.snap()
		square_shown.emit(square)


# ---------------------------------------------------------------- graphics card

## Squares that are in the window together never share a layer.
func _layer(square: Vector2i) -> int:
	return posmod(square.x, window) + posmod(square.y, window) * window


func _make_arrays() -> void:
	var device := RenderingServer.get_rendering_device()
	for i in PICTURES:
		var format := RDTextureFormat.new()
		format.texture_type = RenderingDevice.TEXTURE_TYPE_2D_ARRAY
		format.width = POINTS
		format.height = POINTS
		format.array_layers = window * window
		format.format = RenderingDevice.DATA_FORMAT_R32_SFLOAT
		format.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT
		if i == 2:
			format.format = RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM
			format.mipmaps = 11
			format.add_shareable_format(RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM)
			format.add_shareable_format(RenderingDevice.DATA_FORMAT_R8G8B8A8_SRGB)
		var array := device.texture_create(format, RDTextureView.new())
		_arrays.append(array)
		_textures.append(RenderingServer.texture_rd_create(array, RenderingServer.TEXTURE_LAYERED_2D_ARRAY))


## Terrain3D places its ground textures by distance from 0, 0, so they would all jump when
## everything moves back. This adds each square's own distance in the world instead.
func _patch_shaders() -> void:
	terrain.material.shader_override = _patched(terrain.material.get_shader_rid())
	terrain.material.shader_override_enabled = true
	terrain.material.buffer_shader_override = _patched(terrain.material.get_buffer_shader_rid())
	terrain.material.buffer_shader_override_enabled = true


func _patched(source: RID) -> Shader:
	var changes: Dictionary[String, String] = {
		"uniform vec2 _region_locations[1024];": " uniform vec2 _square_away[225];",
		"vec3 i_vertex = v_vertex;": " i_vertex.xz += _square_away[max(index.z, 0)];",
		"vec2 i_pos = fma(_region_locations[index.z], vec2(_region_size), vec2(index.xy));":
				" i_pos += _square_away[max(index.z, 0)] * _vertex_density;",
	}
	var code := RenderingServer.shader_get_code(source)
	for line in changes:
		if code.count(line) != 1:
			push_error("The shader of Terrain3D has changed, so the ground textures will jump: " + line)
		code = code.replace(line, line + changes[line])
	var shader := Shader.new()
	shader.code = code
	return shader


## Tells the shaders which squares there are, where they are drawn and in which layer.
func _tell_card() -> void:
	if not _has_card:
		return
	var map := PackedInt32Array()
	map.resize(MAP_SQUARES * MAP_SQUARES)
	var places := PackedVector2Array()
	places.resize(MAP_SQUARES * MAP_SQUARES)
	var away := PackedVector2Array()
	away.resize(225)
	for square in _shown:
		var local := square - origin
		var layer := _layer(square)
		map[(local.y + MAP_SQUARES / 2) * MAP_SQUARES + local.x + MAP_SQUARES / 2] = layer + 1
		places[layer] = Vector2(local)
		# Starting again every few squares keeps the numbers small, and so exact.
		away[layer] = Vector2(file_square(square) - local) * SQUARE
	_card_map = map
	for rid: RID in [terrain.material.get_material_rid(), terrain.material.get_buffer_material_rid()]:
		RenderingServer.material_set_param(rid, "_region_map", map)
		RenderingServer.material_set_param(rid, "_region_locations", places)
		RenderingServer.material_set_param(rid, "_square_away", away)
		for i in PICTURES:
			RenderingServer.material_set_param(rid, NAMES[i], _textures[i])
