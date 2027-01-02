extends Node3D
## Rides the bike along a road, or walks, over the 32 km world or today's map, and writes down
## every physics step and every frame. Started with arguments after --:
##   --game              today's world instead of the new one
##   --move=x,z          how many squares the whole map is moved, so the same road is ridden at
##                       another place in the world. Not with --game
##   --road=0 --from=3700 --to=8800   which road of paths.res, and the metres along it
##   --line=x,z,degrees  instead of a road: straight ahead from this place on today's map
##   --speed=30          the most, in m/s. It is slower in corners
##   --view=0            0 to 2 third person, 3 first person
##   --walk              runs instead of riding, as long as --seconds
##   --seconds=60        stop after this long
##   --name=text         writes results/ride_<name>_steps.csv and _frames.csv
##   --picture=500,900   also saves pictures at these metres
## With --fixed-fps 60 before the -- every frame is exactly one physics step, which is needed
## to measure shaking. Without it the frame times are real.

const WARM_UP := 3.0
const SLOW := 33.0

var _options: Dictionary[String, String] = {}
var _world: World
var _bike: Motorcycle
var _player: CapsulePlayer
var _line := PackedVector2Array()
var _along := PackedFloat32Array()
var _at := 0
var _walks := false
var _speed := 30.0
var _state := "loading"
var _ready_for := 0.0
var _started := 0.0
var _seconds := 0.0
var _steps: Array[Dictionary] = []
var _frames: Array[Dictionary] = []
var _events: Array[String] = []
var _last := 0
var _pictures: Array[float] = []
var _limit := 400.0
var _probe := Node.new()
var _fixed := false
var _settle_ms := 0
var _moved := 0


func _ready() -> void:
	process_priority = -1000
	for argument in OS.get_cmdline_user_args():
		_options[argument.trim_prefix("--").get_slice("=", 0)] = argument.get_slice("=", 1) if "=" in argument else "yes"
	_fixed = "--fixed-fps" in OS.get_cmdline_args() or _options.has("fixed")
	_speed = float(_options.get("speed", "30"))
	_limit = float(_options.get("seconds", "400"))
	_walks = _options.has("walk")
	for metres in _options.get("picture", "").split(",", false):
		_pictures.append(float(metres))
	var has_window := DisplayServer.get_name() != "headless"
	if has_window:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		get_window().borderless = true
		get_window().size = Vector2i(1920, 1080)
		get_window().position = Vector2i.ZERO
	var climate: Climate = preload("res://modules/climate/climate.tscn").instantiate()
	climate.hour = 12.0
	add_child(climate)

	var move := Vector2i.ZERO
	if _options.has("game"):
		_world = load("res://modules/world/world.tscn").instantiate()
	else:
		var parts := (_options.get("move", "0,0") as String).split(",")
		move = Vector2i(int(parts[0]), int(parts[1]))
		var streamed := StreamWorld.new()
		streamed.files_from = Vector2i(4, 4) - move
		streamed.moves_back = _options.has("trick")
		Events.world_moved.connect(func(by: Vector3) -> void:
			_moved += 1
			for i in _line.size():
				_line[i] += Vector2(by.x, by.z))
		_world = streamed
	add_child(_world)
	_make_line(Vector2(move) * 2048.0)

	Motorcycle.water_height = _world.water_height
	CapsulePlayer.water_height = _world.water_height
	Motorcycle.ground_kind = _world.ground_kind
	var start := _place(0.0)
	var way := _line[1] - _line[0]
	var turn := Basis(Vector3.UP, atan2(-way.x, -way.y))
	_bike = preload("res://modules/motorcycle/motorcycle.tscn").instantiate()
	add_child(_bike)
	_bike.place_at(Transform3D(turn, start + turn * Vector3(8.0 if _walks else 0.0, 0.0, 0.0)))
	_bike.set_physics_process(false)
	_player = preload("res://modules/player/capsule_player.tscn").instantiate()
	_player.name = "1"
	_player.transform = Transform3D(turn, start + turn * Vector3(-1.5, 0.3, 0.0))
	add_child(_player)
	_player.set_physics_process(false)
	_player.get_node("CameraPivot").view = int(_options.get("view", "0"))
	_world.set_solid_around(_player)
	Events.rider_thrown.connect(func(_id: int, speed: Vector3, impact: float) -> void:
		_events.append("CRASH at %.0f m: hit %.1f m/s, was going %.1f" % [_along[_at], impact, speed.length()]))
	# After everything else has moved, so that it sees what is drawn.
	_probe.process_priority = 1000
	_probe.set_script(preload("res://modules/ground_stream/test/call_late.gd"))
	_probe.call_this = _see_frame
	add_child(_probe)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_last = Time.get_ticks_usec()


func _make_line(move: Vector2) -> void:
	if _options.has("line"):
		var parts := (_options["line"] as String).split(",")
		var from := Vector2(float(parts[0]), float(parts[1]))
		var way := Vector2(0, -1).rotated(-deg_to_rad(float(parts[2])))
		for i in 400:
			_line.append(from + way * i * 10.0 + move)
	else:
		var points: PackedVector3Array = (load("res://modules/world/data/paths.res") as MapPaths).roads[int(_options.get("road", "0"))]["points"]
		var at := 0.0
		for i in points.size():
			if i > 0:
				at += Vector2(points[i].x - points[i - 1].x, points[i].z - points[i - 1].z).length()
			if at >= float(_options.get("from", "3700")) and at <= float(_options.get("to", "8800")):
				_line.append(Vector2(points[i].x, points[i].z) + move)
	_along.append(0.0)
	for i in range(1, _line.size()):
		_along.append(_along[i - 1] + _line[i].distance_to(_line[i - 1]))


func _place(metres: float) -> Vector3:
	var i := clampi(_along.bsearch(metres), 0, _line.size() - 1)
	var place := Vector3(_line[i].x, 0.0, _line[i].y)
	place.y = _world.ground_height(place)
	return place


func _physics_process(delta: float) -> void:
	match _state:
		"loading":
			_ready_for = _ready_for + delta if _world.is_settled() else 0.0
			if _world.is_settled() and _settle_ms == 0:
				_settle_ms = Time.get_ticks_msec()
			if _ready_for > WARM_UP:
				if _walks:
					_player.position.y = _world.ground_height(_player.position) + 0.3
					_state = "going"
				else:
					_bike.ask_to_ride()
					_state = "getting on"
		"getting on":
			if _bike.is_ridden_by_me():
				_state = "going"
		"going":
			_seconds += delta
			if _walks:
				_walk(delta)
			else:
				_ride(delta)
			_note_step()
			if _at >= _line.size() - 4 or _seconds > _limit:
				_state = "done"
				_report.call_deferred()
		"down":
			# After a crash: back on the road a bit further, and on again.
			_ready_for -= delta
			if _ready_for < 0.0 and _bike.rider_id == 0:
				_at = mini(_at + 2, _line.size() - 5)
				var way := _line[_at + 1] - _line[_at]
				var place := Vector3(_line[_at].x, 0.0, _line[_at].y)
				place.y = _world.ground_height(place)
				_bike.place_at(Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.y)), place))
				_bike.ask_to_ride()
				_state = "getting on"


## Steers to a point on the road ahead, and brakes for corners.
func _ride(delta: float) -> void:
	if not _bike.is_ridden_by_me():
		_ready_for = 7.0
		_state = "down"
		return
	var here := Vector2(_bike.global_position.x, _bike.global_position.z)
	_follow(here)
	var speed := maxf(_bike.get_speed(), 0.0)
	var target := _ahead(here, 4.0 + speed * 0.45)
	var gap := target - here
	var ahead := -_bike.global_basis.z
	var side := Vector2(-ahead.z, ahead.x).normalized()
	var bend := 2.0 * gap.dot(side) / maxf(gap.length_squared(), 1.0)
	var most := minf(speed * speed / 2.2, 14.0)
	var steer := clampf(bend * speed * speed / maxf(most, 0.5), -1.0, 1.0)
	# The sharpest bend within braking distance sets the speed.
	var wanted := _speed
	var far := speed * speed / 12.0 + 15.0
	var k := _at
	while k + 6 < _line.size() and _along[k] - _along[_at] < far:
		var a := (_line[k + 3] - _line[k]).normalized()
		var b := (_line[k + 6] - _line[k + 3]).normalized()
		var curve := absf(a.angle_to(b)) / maxf(_along[k + 3] - _along[k], 1.0)
		var allowed := sqrt(5.0 / maxf(curve, 0.0001))
		wanted = minf(wanted, sqrt(allowed * allowed + 2.0 * 5.0 * maxf(_along[k] - _along[_at] - 5.0, 0.0)))
		k += 1
	_bike.drive(clampf((wanted - speed) * 0.6, -1.0, 1.0), steer, false, delta)


## The same movement as running with W and Shift held, without needing the mouse.
func _walk(delta: float) -> void:
	var here := Vector2(_player.global_position.x, _player.global_position.z)
	_follow(here)
	var way := (_ahead(here, 4.0) - here).normalized()
	_player.rotation.y = lerp_angle(_player.rotation.y, atan2(-way.x, -way.y), 1.0 - exp(-6.0 * delta))
	var ahead := -_player.global_basis.z
	if not _player.is_on_floor():
		_player.velocity += _player.get_gravity() * delta
	_player.velocity.x = ahead.x * CapsulePlayer.RUN_SPEED
	_player.velocity.z = ahead.z * CapsulePlayer.RUN_SPEED
	_player.move_and_slide()


func _follow(here: Vector2) -> void:
	while _at < _line.size() - 2 and here.distance_squared_to(_line[_at + 1]) < here.distance_squared_to(_line[_at]):
		_at += 1


func _ahead(here: Vector2, metres: float) -> Vector2:
	var k := mini(_at + 1, _line.size() - 1)
	while k < _line.size() - 1 and here.distance_to(_line[k]) < metres:
		k += 1
	return _line[k]


func _note_step() -> void:
	var body: CharacterBody3D = _player if _walks else _bike
	var place := WorldOrigin.to_world(body.global_position)
	var step := {
		"t": _seconds, "along": _along[_at], "x": place.x, "y": place.y, "z": place.z,
		"ground": _world.ground_height(body.global_position), "kind": _world.ground_kind(body.global_position),
		"speed": Vector2(body.velocity.x, body.velocity.z).length(),
		"touches": _player.is_on_floor() if _walks else _bike.is_on_ground(),
		"square": Vector2i((Vector2(place.x, place.z) / 2048.0).floor()), "moved": _moved,
		"waiting": false if _walks else _bike._needs_ground,
	}
	_steps.append(step)


func _see_frame(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var took := (now - _last) / 1000.0
	_last = now
	if _state != "going":
		return
	var camera := get_viewport().get_camera_3d()
	var limbs := _player.get_node("Survivor")._limbs as Dictionary
	var did := ""
	if _world is StreamWorld:
		did = (_world as StreamWorld).ground.did + (_world as StreamWorld).plants.did
	var frame := { "ms": took, "delta": delta, "along": _along[_at], "did": did,
		"camera": camera.global_transform, "fov": camera.fov,
		"left": (limbs["HandLeft"] as Node3D).global_transform.origin, "right": (limbs["HandRight"] as Node3D).global_transform.origin,
		"bike": _bike.get_node("Visual").global_transform.origin,
		"bars": _bike._part("Steering").global_transform.origin,
		"square": Vector2i((Vector2(camera.global_position.x, camera.global_position.z) / 2048.0).floor()) }
	_frames.append(frame)
	if not _pictures.is_empty() and _along[_at] >= _pictures[0] and DisplayServer.get_name() != "headless":
		_pictures.pop_front()
		get_viewport().get_texture().get_image().save_png("res://modules/ground_stream/results/ride_%s_%d.png" % [_options.get("name", "test"), _along[_at]])


func _report() -> void:
	var label: String = _options.get("name", "test")
	print("RESULT ride %s | %s | view %s | %s" % [label, "today's game" if _options.has("game") else "32 km, moved " + _options.get("move", "0,0"), _options.get("view", "0"), "walking" if _walks else "riding"])
	var first: Dictionary = _steps[0]
	var last: Dictionary = _steps.back()
	var speeds := _steps.map(func(s: Dictionary) -> float: return s["speed"])
	print("  from %.0f, %.0f to %.0f, %.0f: %.0f m in %.0f s, top speed %.1f, loaded after %.1f s" % [first["x"], first["z"], last["x"], last["z"], _along[_at], _seconds, speeds.max(), _settle_ms / 1000.0])
	print("  the world moved back %d times, the last place in the scene is %s" % [_moved, _bike.global_position.round()])
	for thing in _events:
		print("  ", thing)
	# Falling through, holes in the ground, stopping.
	var lowest := 9.0
	var no_ground := 0
	var no_kind := 0
	var waiting := 0
	var borders: Array[int] = []
	for i in _steps.size():
		var s := _steps[i]
		lowest = minf(lowest, s["y"] - s["ground"])
		no_ground += int(s["ground"] <= -33.9)
		no_kind += int(s["kind"] < 0)
		waiting += int(s["waiting"])
		if i > 0 and s["square"] != _steps[i - 1]["square"]:
			borders.append(i)
	print("  deepest below the ground %.2f m, steps without ground height %d, without a kind of ground %d (bridges and jumps too), waiting for solid ground %d, of %d" % [maxf(-lowest, 0.0), no_ground, no_kind, waiting, _steps.size()])
	# A bump is a sudden change of the speed up or down. Compare it around borders and elsewhere.
	var bumps := PackedFloat32Array()
	for i in range(1, _steps.size() - 1):
		var up: float = _steps[i + 1]["y"] - 2.0 * _steps[i]["y"] + _steps[i - 1]["y"]
		bumps.append(absf(up) * 3600.0)
	var sorted := Array(bumps)
	sorted.sort()
	print("  bumps (m/s², up or down): middle %.1f, 99%% below %.1f, most %.1f" % [sorted[sorted.size() / 2], sorted[int(sorted.size() * 0.99)], sorted.back()])
	for i in borders:
		var around := Array(bumps.slice(maxi(i - 7, 0), i + 7))
		print("    border %s to %s at %.0f m (%.0f, %.0f), %.1f m/s: most %.1f, speed half a second before and after %.1f and %.1f" % [
				_steps[i - 1]["square"], _steps[i]["square"], _steps[i]["along"], _steps[i]["x"], _steps[i]["z"], _steps[i]["speed"], around.max(),
				_steps[maxi(i - 30, 0)]["speed"], _steps[mini(i + 30, _steps.size() - 1)]["speed"]])
	if DisplayServer.get_name() != "headless" and not _fixed:
		_report_times()
	if _fixed:
		_report_shaking()
	_save(label)
	get_tree().quit()


func _report_times() -> void:
	var times := _frames.slice(1).map(func(f: Dictionary) -> float: return f["ms"])
	times.sort()
	var worst := times.slice(-maxi(1, times.size() / 100))
	var sum := func(a: float, b: float) -> float: return a + b
	print("  FRAMES %d: average %.2f ms, slowest 1%% %.2f, slowest %.2f, over 33 ms: %d, over 25 ms: %d, video memory %.0f MB" % [
			times.size(), times.reduce(sum) / times.size(), worst.reduce(sum) / worst.size(), times.back(),
			times.filter(func(ms: float) -> bool: return ms > SLOW).size(), times.filter(func(ms: float) -> bool: return ms > 25.0).size(),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
	var slowest := _frames.slice(1)
	slowest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["ms"] > b["ms"])
	for f: Dictionary in slowest.slice(0, 6):
		print("    %.1f ms at %.0f m %s" % [f["ms"], f["along"], f["did"]])


## How far something is from where the frames before and after say it should be, as seen by the
## camera: in millimetres and in pixels on a screen of 1080 lines. Real movement is smooth over
## five frames, so what is left is shaking.
func _report_shaking() -> void:
	for thing: String in ["left", "right"] if _walks else ["left", "right", "bars", "bike"]:
		var mm := 0.0
		var pixels := 0.0
		var most := 0.0
		var count := 0
		var inside := 0
		var seen: Array[PackedFloat64Array] = []
		for f in _frames:
			seen.append(_on_screen(f["camera"], f["fov"], f[thing]))
		for i in range(2, seen.size() - 2):
			var off := [0.0, 0.0, 0.0, 0.0, 0.0]
			for k in 5:
				off[k] = seen[i][k] - (4.0 * (seen[i - 1][k] + seen[i + 1][k]) - seen[i - 2][k] - seen[i + 2][k]) / 6.0
			var off_mm: float = off[0] * off[0] + off[1] * off[1] + off[2] * off[2]
			mm += off_mm
			count += 1
			# Only what is inside the picture counts for the pixels.
			if seen[i][2] < 0.1 or absf(seen[i][3]) > 960.0 or absf(seen[i][4]) > 540.0:
				continue
			var off_pixels: float = off[3] * off[3] + off[4] * off[4]
			inside += 1
			pixels += off_pixels
			most = maxf(most, off_pixels)
		print("  SHAKING of %-5s seen by the camera: %.3f mm. In the picture %d%% of the time, %.3f pixels, most %.2f" % [thing, sqrt(mm / count) * 1000.0, 100 * inside / count, sqrt(pixels / maxi(inside, 1)), sqrt(most)])


## Right, up and away in metres, then across and down in pixels. In 64 bits, so that this sum
## itself adds no error.
func _on_screen(camera: Transform3D, fov: float, place: Vector3) -> PackedFloat64Array:
	var x: float = float(place.x) - float(camera.origin.x)
	var y: float = float(place.y) - float(camera.origin.y)
	var z: float = float(place.z) - float(camera.origin.z)
	var b := camera.basis
	var right := x * b.x.x + y * b.x.y + z * b.x.z
	var up := x * b.y.x + y * b.y.y + z * b.y.z
	var away := -(x * b.z.x + y * b.z.y + z * b.z.z)
	var scale := 540.0 / tan(deg_to_rad(fov) / 2.0) / maxf(away, 0.05)
	return PackedFloat64Array([right, up, away, right * scale, up * scale])


func _save(label: String) -> void:
	var file := FileAccess.open("res://modules/ground_stream/results/ride_%s_steps.csv" % label, FileAccess.WRITE)
	file.store_line("t,along,x,y,z,ground,kind,speed,touches")
	for s in _steps:
		file.store_line("%.3f,%.1f,%.4f,%.4f,%.4f,%.3f,%d,%.2f,%d" % [s["t"], s["along"], s["x"], s["y"], s["z"], s["ground"], s["kind"], s["speed"], int(s["touches"])])
	file = FileAccess.open("res://modules/ground_stream/results/ride_%s_frames.csv" % label, FileAccess.WRITE)
	file.store_line("ms,along,did")
	for f in _frames:
		file.store_line("%.2f,%.1f,%s" % [f["ms"], f["along"], (f["did"] as String).replace(",", ";")])
