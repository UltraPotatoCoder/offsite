extends Node
## Plays the real game without a picture, and checks that every video setting reaches it,
## that the High preset changes nothing, and that settings are saved.
##   godot --headless res://modules/graphics/test/graphics_check.tscn

const FILE := "user://video_check.cfg"

var _problems := 0


func _ready() -> void:
	DirAccess.remove_absolute(FILE)
	var map: Node = load("res://modules/graphics/test/graphics_map.tscn").instantiate()
	map.graphics.path = FILE
	add_child(map)
	# The picture of the game before any setting touched it is in the scenes themselves.
	var made: Node = load("res://modules/climate/climate.tscn").instantiate()
	await Events.session_started
	for i in 30:
		await get_tree().process_frame
	var graphics: Graphics = map.graphics
	var level: Node = map.get_node(^"Main/Level")
	var sun: DirectionalLight3D = level.get_node(^"Climate/Sun")
	var environment: Environment = level.get_node(^"Climate/WorldEnvironment").environment
	var grass: Node3D = level.get_node(^"World/Grass")
	var scatter: Node3D = level.get_node(^"World/Scatter")
	var terrain: Node = level.get_node(^"World/Terrain")
	var screen := get_viewport()

	_expect(graphics.current_preset() == VideoOptions.HIGH, "a new player starts on High")
	for part in Graphics.SHADOW_PARTS:
		_expect(sun.get(part) == made.get_node(^"Sun").get(part), "High leaves the sun as it was made: %s" % part)
	_expect(environment.ssao_enabled and environment.volumetric_fog_enabled, "High has all light effects")
	_expect(screen.msaa_3d == ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d"), "High smooths edges like the project")
	_expect(terrain.tessellation_level == 6 and grass.get_child_count() == 242, "High has all ground detail and grass")

	graphics.use_preset(0)
	await _frames(20)
	_expect(graphics.current_preset() == 0, "the Low preset is recognised")
	_expect(screen.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2 and is_equal_approx(screen.scaling_3d_scale, 0.59), "Low uses FSR")
	_expect(screen.msaa_3d == Viewport.MSAA_DISABLED, "FSR runs without edge smoothing")
	_expect(sun.shadow_enabled and sun.directional_shadow_max_distance == 120.0 and sun.light_angular_distance == 0.0, "Low has short shadows")
	_expect(not environment.ssao_enabled and not environment.volumetric_fog_enabled, "Low has no light effects")
	_expect(terrain.tessellation_level == 0, "Low has flat ground")
	_expect(grass.get_child_count() == 49, "Low has one small layer of grass")
	_expect(is_equal_approx(scatter._reach, 0.6), "Low has simpler trees")
	_expect(scatter.is_settled() or await _settles(scatter), "the trees settle again")

	graphics.set_value(&"grass", 0)
	graphics.set_value(&"shadows", 0)
	await _frames(20)
	_expect(graphics.current_preset() == -1, "a mix of its own is not a preset")
	_expect(grass.get_child_count() == 0 and not sun.shadow_enabled, "grass and shadows can be off")

	# The view follows the slider without growing on its own.
	var camera := screen.get_camera_3d()
	var before := camera.fov
	graphics.set_view(90.0)
	await _frames(5)
	var narrow := camera.fov
	await _frames(30)
	_expect(narrow < before - 5.0 and absf(camera.fov - narrow) < 0.5, "the view gets narrower and stays there")
	graphics.set_view(VideoOptions.START_VIEW)
	await _frames(5)
	_expect(absf(camera.fov - before) < 0.5, "the view comes back")

	# Changing everything quickly, also while tiles are being read.
	for i in 12:
		graphics.use_preset(i % 3)
		await _frames(2)
	for option in VideoOptions.LIST:
		for value: int in VideoOptions.LIST[option]["choices"].size():
			graphics.set_value(option, value)
			await get_tree().process_frame
	graphics.use_preset(VideoOptions.HIGH)
	await _frames(20)
	_expect(await _settles(scatter), "the trees settle after many changes")
	_expect(grass.get_child_count() == 242 and sun.light_angular_distance == made.get_node(^"Sun").light_angular_distance, "High comes back in full")

	graphics.use_preset(1)
	graphics.set_value(&"grass", 3)
	graphics.set_view(95.0)
	var again := Graphics.new()
	again.path = FILE
	add_child(again)
	_expect(again.values == graphics.values and again.view == 95.0, "settings come back after a restart")
	var file := ConfigFile.new()
	file.load(FILE)
	file.set_value("video", "grass", 99)
	file.set_value("video", "shadows", "x")
	file.set_value("video", "view", NAN)
	file.save(FILE)
	again.values = VideoOptions.start_values()
	again.view = VideoOptions.START_VIEW
	again.read()
	_expect(again.values[&"grass"] == 3 and again.values[&"shadows"] == 3 and again.view == VideoOptions.START_VIEW, "bad values are left out")
	again.free()

	var menu: VideoMenu = map.menu
	menu.open()
	_expect(menu._preset.selected == 3 and menu._lists[&"smoothing"].disabled, "the menu shows a mix as Custom")
	menu._lists[&"scale"].item_selected.emit(3)
	_expect(not menu._lists[&"smoothing"].disabled and screen.scaling_3d_scale == 1.0, "a list in the menu changes the game")
	menu.close()

	made.free()
	map.queue_free()
	await _frames(3)
	DirAccess.remove_absolute(FILE)
	print("graphics check: %s" % ("OK" if _problems == 0 else "%d FAILED" % _problems))
	get_tree().quit(mini(_problems, 1))


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _settles(scatter: Node3D) -> bool:
	for i in 1200:
		if scatter.is_settled():
			return true
		await get_tree().process_frame
	return false


func _expect(is_true: bool, what: String) -> void:
	if not is_true:
		_problems += 1
		print("FAILED: %s" % what)
