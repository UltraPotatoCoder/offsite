extends SceneTree
## Measures the ways to swap one square of ground for another, with a full window of 49.
## Prints, for each: the time in the call itself, and the slowest of the frames after it.
##
##   godot --path . --resolution 1920x1080 --script res://modules/ground_stream/probe/swap_options.gd

const FOLDER := "res://modules/world/data/terrain"
const WINDOW := 7
const TRIES := 6

var _terrain: Terrain3D
var _files: PackedStringArray
var _next := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for file in ResourceLoader.list_directory(FOLDER):
		if file.begins_with("terrain3d"):
			_files.append(FOLDER.path_join(file))
	var camera := Camera3D.new()
	camera.position = Vector3(1024, 300, 1024)
	camera.rotation.x = -0.4
	camera.far = 20000.0
	root.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0.0)
	root.add_child(sun)
	_terrain = Terrain3D.new()
	_terrain.mesh_lods = 8
	_terrain.tessellation_level = 6
	_terrain.material = load("res://modules/art/ground/ground_material.tres").duplicate()
	_terrain.assets = load("res://modules/art/ground/ground.tres")
	_terrain.collision_mode = 0
	_terrain.set_camera(camera)
	root.add_child(_terrain)
	# Only after it is in the tree: before that, Terrain3D ignores the region size.
	_terrain.vertex_spacing = 2.0
	_terrain.region_size = 1024

	var started := Time.get_ticks_usec()
	var first := _load_next(Vector2i.ZERO)
	print("files %d, one file read on the main thread: %.1f ms" % [_files.size(), _since(started)])
	for map in first.get_maps():
		print("  map %d x %d, format %d, mipmaps %s, %.2f MB" % [map.get_width(), map.get_height(), map.get_format(), map.has_mipmaps(), map.get_data_size() / 1048576.0])
	for z in WINDOW:
		for x in WINDOW:
			_terrain.data.add_region(_load_next(Vector2i(x - 3, z - 3)), false)
	started = Time.get_ticks_usec()
	_terrain.data.update_maps()
	print("first update_maps of 49: %.1f ms, texture memory %.0f MB" % [_since(started), _textures()])
	for i in 60:
		await process_frame
	await _measure("nothing, for comparison", func(_i: int) -> void: pass)

	await _measure("1. remove_region and add_region, each with update", func(i: int) -> void:
		var place := Vector2i(i % 7 - 3, 3)
		_terrain.data.remove_regionl(place, true)
		_terrain.data.add_region(_ready_region(place), true))
	await _measure("2. both without update, then one update_maps()", func(i: int) -> void:
		var place := Vector2i(i % 7 - 3, 3)
		_terrain.data.remove_regionl(place, false)
		_terrain.data.add_region(_ready_region(place), false)
		_terrain.data.update_maps())
	await _measure("3. the same, update_maps(all_regions = false)", func(i: int) -> void:
		var place := Vector2i(i % 7 - 3, 3)
		_terrain.data.remove_regionl(place, false)
		_terrain.data.add_region(_ready_region(place), false)
		_terrain.data.update_maps(Terrain3DRegion.TYPE_MAX, false))
	await _measure("4. fixed pool: new pictures in an existing region, edited only", func(i: int) -> void:
		var region: Terrain3DRegion = _terrain.data.get_region(Vector2i(i % 7 - 3, 2))
		var fresh := _ready_region(Vector2i.ZERO)
		region.set_maps(fresh.get_maps())
		region.edited = true
		_terrain.data.update_maps(Terrain3DRegion.TYPE_MAX, false)
		region.edited = false)
	await _measure("4b. the same, only the height map", func(i: int) -> void:
		var region: Terrain3DRegion = _terrain.data.get_region(Vector2i(i % 7 - 3, 2))
		region.height_map = _ready_region(Vector2i.ZERO).height_map
		region.edited = true
		_terrain.data.update_maps(Terrain3DRegion.TYPE_HEIGHT, false)
		region.edited = false)
	await _measure("5. add and remove without any update (only the processor's copy)", func(i: int) -> void:
		var place := Vector2i(i % 7 - 3, 3)
		_terrain.data.remove_regionl(place, false)
		_terrain.data.add_region(_ready_region(place), false))
	print("  get_height still works then: ", _terrain.data.get_height(Vector3(100, 0, 7000)))

	# Own texture array, made on the graphics card with a fixed number of layers.
	var device := RenderingServer.get_rendering_device()
	var format := RDTextureFormat.new()
	format.width = 1024
	format.height = 1024
	format.array_layers = 49
	format.texture_type = RenderingDevice.TEXTURE_TYPE_2D_ARRAY
	format.format = RenderingDevice.DATA_FORMAT_R32_SFLOAT
	format.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT \
			| RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	var array := device.texture_create(format, RDTextureView.new())
	await _measure("6. own array, texture_update of one 4 MB layer", func(i: int) -> void:
		device.texture_update(array, i, _bytes()))
	await _measure("7. own array, 4 MB texture made on a worker, copied on the card", func(i: int) -> void:
		device.texture_copy(RenderingServer.texture_get_rd_texture(_made[i]), array, Vector3.ZERO, Vector3.ZERO,
				Vector3(1024, 1024, 1), 0, 0, 0, i), true)
	device.free_rid(array)
	_terrain.queue_free()
	await process_frame
	quit()


var _prepared: Terrain3DRegion
var _data: PackedByteArray
var _made: Array[RID] = []


func _ready_region(place: Vector2i) -> Terrain3DRegion:
	_prepared.location = place
	return _prepared


func _bytes() -> PackedByteArray:
	return _data


func _load_next(place: Vector2i) -> Terrain3DRegion:
	_next += 1
	var region: Terrain3DRegion = ResourceLoader.load(_files[_next % _files.size()], "", ResourceLoader.CACHE_MODE_IGNORE)
	region.location = place
	return region


func _make_texture(image: Image) -> void:
	_made.append(RenderingServer.texture_2d_create(image))


func _measure(label: String, action: Callable, on_worker := false) -> void:
	var calls: Array[float] = []
	var frames: Array[float] = []
	_made.clear()
	for i in TRIES:
		_prepared = _load_next(Vector2i.ZERO)
		_data = _prepared.height_map.get_data()
		if on_worker:
			var job := WorkerThreadPool.add_task(_make_texture.bind(_prepared.height_map))
			var making := 0.0
			while not WorkerThreadPool.is_task_completed(job):
				var from := Time.get_ticks_usec()
				await process_frame
				making = maxf(making, _since(from))
			WorkerThreadPool.wait_for_task_completion(job)
			frames.append(making)
		for k in 12:
			await process_frame
		var started := Time.get_ticks_usec()
		action.call(i)
		calls.append(_since(started))
		var slowest := 0.0
		var last := started
		for k in 5:
			await process_frame
			slowest = maxf(slowest, (Time.get_ticks_usec() - last) / 1000.0)
			last = Time.get_ticks_usec()
		frames.append(slowest)
	for texture in _made:
		RenderingServer.free_rid(texture)
	print("%-70s call %6.1f ms (most %6.1f), slowest frame %6.1f ms, textures %.0f MB" % [label,
			calls.reduce(func(a: float, b: float) -> float: return a + b) / calls.size(), calls.max(), frames.max(), _textures()])


func _textures() -> float:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0


func _since(from: int) -> float:
	return (Time.get_ticks_usec() - from) / 1000.0
