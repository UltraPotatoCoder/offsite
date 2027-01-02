extends Node3D
## Flies over the pretend 100 x 100 km world and measures every frame. Without arguments you
## fly yourself: WASD and the mouse, Space and Ctrl, Shift for fast, Esc to free the mouse.
##
## To measure, add arguments after --:
##   --fly=stream       the new loading. world is the game's own map, and bare is that
##                      without the parts the new one does not have: grass, water, bridges, trails
##   --speed=30         metres per second
##   --squares=5        how far, in squares of 2048 m
##   --diagonal         south-east instead of east
##   --window=7         squares of ground along one side
##   --world=16         squares along one side, 32.8 km, and then nothing ever moves back
##   --from=12.8        where to start, in squares from the north-west corner, both ways
##   --no-plants, --plain-light, --name=text, --picture=file.png

const WORLD_SQUARES := 49
## The game's own map has its corner at -4, -4, and this square of the big world uses the same file.
const CORNER := Vector2i(24, 24)
const START := Vector2(1192.0, 9216.0) # metres from that corner, when flying east
const START_DIAGONAL := Vector2(1192.0, 1192.0)
const HEIGHT := 15.0
const WARM_UP := 6.0
const SLOW := 33.0

var _options: Dictionary[String, String] = {}
var _ground: GroundStream
var _plants: Foliage
var _world: Node3D
var _camera: Camera3D
var _flying := false
var _way := Vector3.RIGHT
var _speed := 30.0
var _length := 0.0
var _flown := 0.0
var _wait := 0.0
var _last := 0
var _rows: Array[Dictionary] = []
var _missing := 0
var _text := Label.new()
var _settle_ms := 0
var _pictures_left := PackedFloat32Array()


func _ready() -> void:
	# Before everything else, so that one row is one whole frame.
	process_priority = -1000
	for argument in OS.get_cmdline_user_args():
		_options[argument.trim_prefix("--").get_slice("=", 0)] = argument.get_slice("=", 1) if "=" in argument else "yes"
	_flying = _options.has("fly")
	_speed = float(_options.get("speed", "30"))
	_length = float(_options.get("squares", "5")) * GroundStream.SQUARE
	if _options.has("diagonal"):
		_way = Vector3(1, 0, 1).normalized()
	_add_light()
	_add_camera()
	if _options.get("fly", "stream") == "stream":
		_add_stream()
	else:
		_add_world(_options["fly"] == "bare")
	add_child(_text)
	_text.position = Vector2(16, 12)
	_text.add_theme_font_size_override("font_size", 20)
	_text.add_theme_constant_override("outline_size", 6)
	_text.add_theme_color_override("font_outline_color", Color.BLACK)
	_text.visible = not _flying
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if _flying:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		# Without a title bar, because that would take a part of the 1080 lines.
		get_window().borderless = true
		get_window().size = Vector2i(1920, 1080)
		get_window().position = Vector2i.ZERO
	_last = Time.get_ticks_usec()


func _add_light() -> void:
	if _options.has("plain-light"):
		var sun := DirectionalLight3D.new()
		sun.rotation = Vector3(-0.8, 0.5, 0.0)
		sun.shadow_enabled = true
		add_child(sun)
		return
	var climate: Climate = preload("res://modules/climate/climate.tscn").instantiate()
	climate.hour = 12.0
	add_child(climate)


func _add_camera() -> void:
	_camera = Camera3D.new() if _flying else FlyCamera.new()
	_camera.far = 20000.0
	add_child(_camera)
	_camera.make_current()
	var start := START_DIAGONAL if _options.has("diagonal") else START
	if _options.get("fly", "stream") != "stream":
		_camera.position = Vector3(start.x - 8192.0, 200.0, start.y - 8192.0)
	else:
		# The square with the camera is the one at 0, 0.
		_camera.position = Vector3(fposmod(start.x, GroundStream.SQUARE), 200.0, fposmod(start.y, GroundStream.SQUARE))
	if _options.has("world"):
		var from := (float(_options.get("from", "8")) - int(_options["world"]) / 2.0) * GroundStream.SQUARE
		_camera.position = Vector3(from, 200.0, from)
	_camera.look_at(_camera.position + _way - Vector3.UP * 0.08)


func _add_stream() -> void:
	_ground = GroundStream.new()
	_ground.world_squares = WORLD_SQUARES
	_ground.window = int(_options.get("window", "7"))
	_ground.assets = preload("res://modules/art/ground/ground.tres")
	_ground.material = preload("res://modules/art/ground/ground_material.tres")
	var start := START_DIAGONAL if _options.has("diagonal") else START
	_ground.origin = CORNER + Vector2i((start / GroundStream.SQUARE).floor())
	if _options.has("world"):
		_ground.world_squares = int(_options["world"])
		_ground.origin = Vector2i.ONE * (_ground.world_squares / 2)
		_ground.moves_back = false
	_ground.moved_back.connect(func(by: Vector3) -> void: _camera.position += by)
	if not _options.has("no-plants"):
		_plants = Foliage.new()
		_ground.square_shown.connect(func(square: Vector2i) -> void:
			_plants.show_square(square, _ground.file_square(square), _ground.corner_of(square)))
		_ground.square_dropped.connect(_plants.drop_square)
		_ground.moved_back.connect(_plants.move_by)
		add_child(_plants)
	add_child(_ground)


func _add_world(bare: bool) -> void:
	_world = load("res://modules/world/world.tscn").instantiate()
	if bare:
		for part: String in ["Trails", "Grass", "Water", "Bridges"]:
			_world.get_node(part).free()
	add_child(_world)


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var took := (now - _last) / 1000.0
	_last = now
	if not _flying:
		_show_facts()
		return
	var settled := _ground.is_settled() and (_plants == null or _plants.is_settled()) if _ground != null else bool(_world.is_settled())
	if _wait < WARM_UP:
		if settled:
			if _settle_ms == 0:
				_settle_ms = Time.get_ticks_msec()
			_wait += delta
		_fly(0.0)
		return
	if _flown > 0.0:
		_note(took)
	_fly(_speed * minf(delta, 0.1))
	if _flown >= _length * (sqrt(2.0) if _options.has("diagonal") else 1.0):
		_flying = false
		_report()


func _fly(metres: float) -> void:
	_flown += metres
	_camera.position += _way * metres
	# Smoothly over the highest ground just ahead.
	var ground := -INF
	for ahead: float in [0.0, 0.5, 1.0, 2.0]:
		var height := _height(_camera.position + _way * ahead * _speed)
		if is_nan(height):
			_missing += 1 if metres > 0.0 else 0
		else:
			ground = maxf(ground, maxf(height, 0.0))
	if ground > -INF:
		var wanted := ground + HEIGHT
		_camera.position.y = wanted if metres == 0.0 else lerpf(_camera.position.y, wanted, 1.0 - exp(-metres / _speed * 2.0))


func _height(place: Vector3) -> float:
	return _ground.ground_height(place) if _ground != null else _world.terrain.data.get_height(place)


## One row per frame: this is called in the next one, when its time is known.
func _note(took: float) -> void:
	var row := { "ms": took, "at": _flown,
		"scripts": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		"draw": RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu(),
		"card": RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), "did": "", "own": 0.0 }
	if _ground != null:
		row["did"] = _ground.did + (_plants.did if _plants != null else "")
		row["own"] = _ground.did_ms + (_plants.did_ms if _plants != null else 0.0)
	_rows.append(row)


func _report() -> void:
	var label: String = _options.get("name", _options["fly"])
	var times := _rows.map(func(row: Dictionary) -> float: return row["ms"])
	times.sort()
	var total: float = times.reduce(func(a: float, b: float) -> float: return a + b)
	var worst := times.slice(-maxi(1, times.size() / 100))
	var worst_average: float = worst.reduce(func(a: float, b: float) -> float: return a + b) / worst.size()
	var over := times.filter(func(ms: float) -> bool: return ms > SLOW).size()
	var own: Array = _rows.map(func(row: Dictionary) -> float: return row["own"])
	var mega := 1048576.0
	print("RESULT %s | %s | %.0f m/s | %d frames in %.0f s" % [label, get_window().size, _speed, times.size(), total / 1000.0])
	print("  average %.2f ms, middle %.2f, slowest 1%% average %.2f, 99th %.2f, slowest %.2f, over 33 ms: %d, over 25 ms: %d" % [
			total / times.size(), times[times.size() / 2], worst_average, times[int(times.size() * 0.99)], times.back(), over,
			times.filter(func(ms: float) -> bool: return ms > 25.0).size()])
	print("  textures %.0f MB, buffers %.0f MB, video memory %.0f MB, Godot's memory %.0f MB, draw calls %d, triangles %.1f M" % [
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / mega,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / mega,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / mega,
			OS.get_static_memory_usage() / mega,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000000.0])
	print("  own scripts: average %.2f ms, most %.2f. Settled after %.1f s. No ground below: %d times" % [
			own.reduce(func(a: float, b: float) -> float: return a + b) / own.size(), own.max(), _settle_ms / 1000.0, _missing])
	if _ground != null:
		_print_loads("ground", _ground.load_times)
		print("  ground arrays %.0f MB" % (_ground.card_bytes() / mega))
		if _plants != null:
			_print_loads("plants", _plants.load_times)
	var slowest := _rows.duplicate()
	slowest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["ms"] > b["ms"])
	print("  the slowest frames:")
	for row: Dictionary in slowest.slice(0, maxi(10, mini(over, 25))):
		print("    %.1f ms at %.0f m (drawing on the processor %.1f, graphics card %.1f, own scripts %.1f) %s" % [
				row["ms"], row["at"], row["draw"], row["card"], row["own"], row["did"]])
	# What the frames cost in which something happened, against the others.
	var kinds: Dictionary[String, Array] = {}
	for row in _rows:
		for thing: String in (row["did"] as String).split(", ", false) if row["did"] != "" else PackedStringArray(["nothing"]):
			if thing.ends_with("plant tiles"):
				thing = "plant tiles"
			if not kinds.has(thing):
				kinds[thing] = []
			kinds[thing].append(row["ms"])
	for thing in kinds:
		var list := kinds[thing]
		print("    frames with %-22s %6d, average %.2f ms, slowest %.2f" % [thing, list.size(), list.reduce(func(a: float, b: float) -> float: return a + b) / list.size(), list.max()])
	var file := FileAccess.open("res://modules/ground_stream/results/%s.csv" % label, FileAccess.WRITE)
	if file != null:
		file.store_line("ms,metres,scripts_ms,draw_ms,card_ms,own_ms,did")
		for row in _rows:
			file.store_line("%.2f,%.0f,%.2f,%.2f,%.2f,%.2f,%s" % [row["ms"], row["at"], row["scripts"], row["draw"], row["card"], row["own"], (row["did"] as String).replace(",", ";")])
	var output: Array = []
	OS.execute("tasklist", ["/fi", "PID eq %d" % OS.get_process_id(), "/fo", "csv", "/nh"], output)
	print("  Windows says: ", str(output[0]).strip_edges())
	if _options.has("picture"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_options["picture"])
	get_tree().quit()


func _print_loads(label: String, times: PackedFloat32Array) -> void:
	var sorted := Array(times)
	sorted.sort()
	print("  reading a square of %s on a worker thread: average %.0f ms, slowest %.0f, %d squares" % [label,
			sorted.reduce(func(a: float, b: float) -> float: return a + b) / sorted.size(), sorted.back(), sorted.size()])


func _show_facts() -> void:
	if _ground == null:
		return
	var square := _ground.world_square(_camera.position)
	var away := _camera.position - _ground.corner_of(square)
	var mega := 1048576.0
	_text.text = "%d frames per second\nIn the big world: %.2f km east, %.2f km south, %d m high\nSquare %d, %d. Ground loaded: %d squares\nVideo memory: %d MB" % [
		Engine.get_frames_per_second(), (square.x * 2048.0 + away.x) / 1000.0, (square.y * 2048.0 + away.z) / 1000.0, _camera.position.y,
		square.x, square.y, _ground.shown_count(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / mega]
