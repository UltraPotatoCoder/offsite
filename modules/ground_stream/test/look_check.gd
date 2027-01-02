extends Node
## Takes pictures from fixed places with time standing still, and compares them.
##
##   godot --path . res://modules/ground_stream/test/look_check.tscn -- --part=jump
##   parts: jump (before and after moving back to the middle), same (against the game's own map),
##   window=3 and so on (the view from a hill with that many squares)

const OUT := "res://modules/ground_stream/results/"
## Places on the game's own map: x, z, metres above the ground, way to look in degrees.
const SPOTS: Array[Vector4] = [Vector4(-7000, 1024, 15, -90), Vector4(1900, 1300, 15, 227), Vector4(3800, -1700, 15, 288), Vector4(300, -5000, 15, 290)]
const HILLS: Array[Vector4] = [Vector4(300, -5000, 40, 180), Vector4(1900, 1300, 120, 40), Vector4(3800, -1700, 60, 100)]

var _camera := Camera3D.new()
var _ground: GroundStream
var _plants: Foliage
var _climate: Climate


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var part := "jump"
	for argument in OS.get_cmdline_user_args():
		part = argument.get_slice("=", 1) if argument.begins_with("--part") else part
	get_tree().root.borderless = true
	get_tree().root.size = Vector2i(1920, 1080)
	_climate = load("res://modules/climate/climate.tscn").instantiate()
	_climate.hour = 12.0
	get_tree().root.add_child(_climate)
	_camera.far = 20000.0
	get_tree().root.add_child(_camera)
	_camera.make_current()
	if part == "jump":
		await _check_jump()
	elif part == "corner":
		await _check_corner()
	elif part == "same":
		await _check_same()
	else:
		await _check_window(int(part))
	get_tree().quit()


func _add_stream(window: int) -> void:
	_ground = GroundStream.new()
	_ground.window = window
	_ground.assets = load("res://modules/art/ground/ground.tres")
	_ground.material = load("res://modules/art/ground/ground_material.tres")
	_ground.origin = Vector2i(28, 28)
	_plants = Foliage.new()
	_ground.square_shown.connect(func(square: Vector2i) -> void:
		_plants.show_square(square, _ground.file_square(square), _ground.corner_of(square)))
	_ground.square_dropped.connect(_plants.drop_square)
	_ground.moved_back.connect(_plants.move_by)
	_ground.moved_back.connect(func(by: Vector3) -> void: _camera.position += by)
	get_tree().root.add_child(_plants)
	get_tree().root.add_child(_ground)


func _go(spot: Vector4) -> void:
	# Places on the game's map are the same in the big world's squares 24 to 31.
	var here := Vector2i((Vector2(spot.x, spot.y) / 2048.0).floor())
	var shift := _ground.origin - Vector2i(28, 28) if _ground != null else Vector2i.ZERO
	_camera.position = Vector3(spot.x - shift.x * 2048.0, 2000.0, spot.y - shift.y * 2048.0)
	_camera.rotation = Vector3(-0.08, deg_to_rad(spot.w), 0.0)
	if here == Vector2i.MAX:
		return
	for i in 30:
		await get_tree().process_frame
	while not (_ground.is_settled() and (_plants.is_settled() or _plants.process_mode == Node.PROCESS_MODE_DISABLED)):
		await get_tree().process_frame
	_camera.position.y = _ground.ground_height(_camera.position) + spot.z
	while not (_ground.is_settled() and (_plants.is_settled() or _plants.process_mode == Node.PROCESS_MODE_DISABLED)):
		await get_tree().process_frame
	await _still()


func _still() -> void:
	for i in 40:
		await get_tree().process_frame
	Engine.time_scale = 0.0
	for i in 5:
		await get_tree().process_frame


func _picture() -> Image:
	await RenderingServer.frame_post_draw
	var image := get_tree().root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	return image


## The share of points that differ clearly, and the average difference of all, 0 to 255.
func _difference(a: Image, b: Image) -> String:
	var one := a.get_data()
	var two := b.get_data()
	var total := 0
	var clear := 0
	var count := 0
	for i in range(0, one.size(), 7):
		var apart := absi(one[i] - two[i])
		total += apart
		clear += 1 if apart > 16 else 0
		count += 1
	return "average difference %.3f of 255, clearly different %.3f%%" % [float(total) / count, 100.0 * clear / count]


func _check_jump() -> void:
	_add_stream(5)
	var only := OS.get_cmdline_user_args()
	if "--no-plants" in only:
		_plants.visible = false
		_plants.process_mode = Node.PROCESS_MODE_DISABLED
	if "--flat" in only:
		_ground.terrain.material.displacement_scale = 0.0
	for i in SPOTS.size():
		Engine.time_scale = 1.0
		await _go(SPOTS[i])
		var before := await _picture()
		var again := await _picture()
		print("spot %d, two frames without a jump: %s" % [i, _difference(before, again)])
		_ground._move_back(Vector2i(1, -1) if i % 2 == 0 else Vector2i(-1, 1))
		var first := await _picture()
		print("spot %d, first frame after the jump:  %s" % [i, _difference(before, first)])
		for k in 5:
			await get_tree().process_frame
		print("spot %d, a few frames later:          %s" % [i, _difference(before, await _picture())])
		if "--nudge" in only:
			for by: float in [300.0, -300.0]:
				_camera.position.x += by
				for k in 5:
					await get_tree().process_frame
			print("spot %d, after moving 300 m and back: %s" % [i, _difference(before, await _picture())])
			_ground._move_back(Vector2i(2, 1))
			for by: float in [300.0, -300.0]:
				_camera.position.x += by
				for k in 5:
					await get_tree().process_frame
			print("spot %d, a second jump, moved again: %s" % [i, _difference(before, await _picture())])
		before.save_jpg(OUT + "jump_%d_before.jpg" % i)
		first.save_jpg(OUT + "jump_%d_after.jpg" % i)


## A corner of a world of 16 squares, against the same place near 0, 0.
func _check_corner() -> void:
	_add_stream(7)
	_ground.world_squares = 16
	_ground.origin = Vector2i(8, 8)
	_ground.moves_back = false
	for turn: float in [45.0, 20.0]:
		Engine.time_scale = 1.0
		_camera.position = Vector3(1900.0, 2000.0, 1900.0) + _ground.corner_of(Vector2i(15, 15))
		_camera.rotation = Vector3(-0.08, deg_to_rad(turn), 0.0)
		for i in 30:
			await get_tree().process_frame
		while not (_ground.is_settled() and _plants.is_settled()):
			await get_tree().process_frame
		_camera.position.y = _ground.ground_height(_camera.position) + 15.0
		await _still()
		var far := await _picture()
		print("camera at ", _camera.position)
		_ground._move_back(Vector2i(7, 7))
		var near := await _picture()
		print("corner of 32 km against the middle: ", _difference(far, near))
		far.save_jpg(OUT + "corner_%d.jpg" % turn)
		_ground._move_back(Vector2i(-7, -7))


func _check_same() -> void:
	_add_stream(9)
	var pictures: Array[Image] = []
	var heights: Array[float] = []
	for spot in SPOTS:
		Engine.time_scale = 1.0
		await _go(spot)
		heights.append(_camera.position.y)
		pictures.append(await _picture())
	_ground.free()
	_plants.free()
	_ground = null
	var world: World = load("res://modules/world/world.tscn").instantiate()
	for part: String in ["Trails", "Grass", "Water", "Bridges"]:
		world.get_node(part).free()
	get_tree().root.add_child(world)
	for i in SPOTS.size():
		Engine.time_scale = 1.0
		_camera.position = Vector3(SPOTS[i].x, heights[i], SPOTS[i].y)
		_camera.rotation = Vector3(-0.08, deg_to_rad(SPOTS[i].w), 0.0)
		for k in 30:
			await get_tree().process_frame
		while not world.is_settled():
			await get_tree().process_frame
		await _still()
		var own := await _picture()
		print("spot %d, new against the game's own map: %s, height %.2f and %.2f" % [i, _difference(own, pictures[i]), heights[i], world.ground_height(_camera.position) + SPOTS[i].z])
		own.save_jpg(OUT + "same_%d_game.jpg" % i)
		pictures[i].save_jpg(OUT + "same_%d_new.jpg" % i)


func _check_window(window: int) -> void:
	_add_stream(window)
	for i in HILLS.size():
		Engine.time_scale = 1.0
		await _go(HILLS[i])
		(await _picture()).save_jpg(OUT + "hill_%d_window_%d.jpg" % [i, window])
	print("window %d done, video memory %.0f MB" % [window, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
