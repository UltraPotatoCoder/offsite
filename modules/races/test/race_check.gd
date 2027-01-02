extends Node3D
## Checks the clock, and then several copies of the game ride a lap each and check that they
## all see the same scoreboard. The first copy hosts, the others join by themselves:
##
##   godot --headless res://modules/races/test/race_check.tscn -- --players=3
##
## Start that line three times at once. The one that also gets --late joins after a lap.

const Practice := preload("res://modules/races/test/practice_track.gd")
const PLAYER := preload("res://modules/player/capsule_player.tscn")
const WAIT_SECONDS := 60.0

var _expected := 1
var _late := false
var _problems := PackedStringArray()

@onready var _races: RaceTracks = $RaceTracks


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--players="):
			_expected = argument.get_slice("=", 1).to_int()
		elif argument == "--late":
			_late = true
	Motorcycle.water_height = func(_place: Vector3) -> float: return -INF
	CapsulePlayer.water_height = Motorcycle.water_height
	_check_clock()
	_races.ground_height = func(place: Vector3) -> float: return Practice.height_at(place.x, place.z)
	_races.add_track("Sandbox", Practice.points(), Practice.HALF_WIDTH)
	$PlayerSpawner.spawn_function = _create_player
	Events.session_started.connect(func(is_host: bool) -> void: if is_host: _add_player(1))
	Events.player_joined.connect(_add_player)
	if _late:
		await get_tree().create_timer(25.0).timeout
	Net.quick_play()
	_run()


# ------------------------------------------------------------------------ the clock

func _check_clock() -> void:
	var points := Practice.points()
	var once := _ridden(points, 10.0, 60.0)
	_expect(once[0] == [LapClock.Result.STARTED, LapClock.Result.FINISHED], "a lap is not counted: %s" % [once[0]])
	# 10 m/s, so the time is known, also when the game runs slowly.
	_expect(absf(once[1] - once[2] / 10.0) < 0.02, "a lap of %.2f s took %.2f" % [once[2] / 10.0, once[1]])
	var slow := _ridden(points, 10.0, 17.0)
	_expect(absf(slow[1] - once[1]) < 0.02, "17 frames per second change a lap from %.3f to %.3f s" % [once[1], slow[1]])
	var cut := points.duplicate()
	for i in range(40, 100):
		cut[i] = cut[40].lerp(cut[100], (i - 40) / 60.0)
	_expect(_ridden(cut, 10.0, 60.0, points)[0] == [LapClock.Result.STARTED, LapClock.Result.CUT], "a shortcut counts")
	var back := points.duplicate()
	back.reverse()
	_expect(LapClock.Result.FINISHED not in _ridden(back, 10.0, 60.0, points)[0], "riding the wrong way counts")
	_expect(LapClock.as_text(83.456) == "1:23.46" and LapClock.as_text(59.999) == "1:00.00", "times are written wrong")
	_expect(TimeBoard.as_name(" João_d'Ávila 日本 ") == "JOAO DAVILA" and TimeBoard.as_name("日本") == "", "names are written wrong")


## Follows a line from 10 m before its start to 10 m past it. Returns what the clock said, the
## time of the lap and the metres of it.
func _ridden(line: PackedVector3Array, speed: float, frames: float, track := line) -> Array:
	var clock := LapClock.new(track, Practice.HALF_WIDTH)
	var curve := Curve3D.new()
	curve.bake_interval = 0.05
	for i in range(line.size() - 5, line.size()):
		curve.add_point(line[i] * Vector3(1, 0, 1))
	for point in line:
		curve.add_point(point * Vector3(1, 0, 1))
	for i in 6:
		curve.add_point(line[i] * Vector3(1, 0, 1))
	var said := []
	var at := 0.0
	while at < curve.get_baked_length():
		var result := clock.move(curve.sample_baked(at) + Vector3.UP * clock._line.y, 1.0 / frames)
		if result != LapClock.Result.NOTHING:
			said.append(result)
		at += speed / frames
	return [said, clock.last_lap, clock.length]


func _expect(is_right: bool, problem: String) -> void:
	if not is_right:
		_problems.append(problem)


# ----------------------------------------------------------------------- the riders

func _run() -> void:
	if not await _until(func() -> bool: return $Players.has_node(str(multiplayer.get_unique_id()))):
		_finish("did not get a player")
		return
	var me := multiplayer.get_unique_id()
	# These copies all run on one PC, but are different riders.
	_races.rider_id = str(me)
	_races.rider_name = "Zoë %d" % me
	if _late and not await _until(func() -> bool: return _shown().size() >= 1):
		_finish("joined late and did not get the board")
		return
	var bike: Motorcycle = $Bikes.get_child($Players.get_node(str(me)).slot)
	bike.ask_to_ride()
	if not await _until(bike.is_ridden_by_me):
		_finish("could not get on")
		return
	bike.set_physics_process(false)
	var line := Practice.points()
	var at := line.size() - 8
	var clock: LapClock = _races._tracks["Sandbox"].clock
	var deadline := Time.get_ticks_msec() + int(WAIT_SECONDS * 1000.0)
	while clock.last_lap == 0.0 and Time.get_ticks_msec() < deadline and bike.is_ridden_by_me():
		await get_tree().physics_frame
		while _flat(bike.global_position).distance_to(_flat(line[at % line.size()])) < 7.0:
			at += 1
		var gap := _flat(line[at % line.size()]) - _flat(bike.global_position)
		var forward := -bike.global_basis.z
		var speed := maxf(bike.get_speed(), 0.0)
		var bend := 2.0 * gap.dot(Vector2(-forward.z, forward.x).normalized()) / maxf(gap.length_squared(), 1.0)
		bike.drive(clampf((11.0 - speed) * 0.6, -1.0, 1.0),
				clampf(bend * speed * speed / maxf(minf(speed * speed / 2.2, 14.0), 0.5), -1.0, 1.0), false, 1.0 / 60.0)
	if clock.last_lap == 0.0:
		_finish("did not finish a lap")
		return
	bike.set_physics_process(true)
	# Out of the way of who comes next.
	bike.place_at(Transform3D(Basis(), Vector3(bike.get_index() * 4.0, 1.0, 0.0)))
	if not await _until(func() -> bool: return _shown().size() == _expected):
		_finish("sees %d of %d times" % [_shown().size(), _expected])
		return
	if not _shown().any(func(seconds: float) -> bool: return is_equal_approx(seconds, clock.last_lap)):
		_finish("its own time is not on the board")
		return
	var names := _races._tracks["Sandbox"].board.rows.map(func(row: Dictionary) -> String: return row["name"])
	if "ZOE %d" % me not in names and ("ZOE %d" % me).left(TimeBoard.NAME_LETTERS) not in names:
		_finish("its own name is not on the board: %s" % [names])
		return
	var sorted := _shown()
	sorted.sort()
	if sorted != _shown():
		_finish("the board is not in order")
		return
	if _expected == 1:
		_check_keeping()
		_check_name()
	print("race board: ", _shown())
	await get_tree().create_timer(5.0).timeout
	_finish("")


## The player types another name at the board. It has to change there, and stay.
func _check_name() -> void:
	_races.name_file = "user://race_check_name.txt"
	_races._tracks["Sandbox"].board.handle.used.emit(1)
	var screen: NameScreen = _races.get_node("NameScreen")
	_expect(screen.visible, "the name screen does not open")
	(screen.get_node("Window/Lines/Name") as LineEdit).text_submitted.emit("flows")
	_expect(not screen.visible, "the name screen does not close")
	_expect(_races._tracks["Sandbox"].board.rows[0]["name"] == "FLOWS", "a chosen name is not on the board")
	var again: RaceTracks = load("res://modules/races/race_tracks.tscn").instantiate()
	again.name_file = _races.name_file
	_races.add_child(again)
	_expect(again.rider_name == "FLOWS", "a chosen name is not kept")
	again.free()
	DirAccess.remove_absolute(_races.name_file)


## What the host keeps: only better times, nothing impossible, and the same after loading.
func _check_keeping() -> void:
	var best := _shown()[0]
	_races._report_lap("Sandbox", 2.0, _races._my_id(), "x")
	_expect(_shown() == [best], "an impossible time counts")
	for id in ["b", "c", "d", "e"]:
		_races._keep("Sandbox", best + 10.0, id)
	_races._keep("Sandbox", best + 5.0, "e")
	_races._keep("Sandbox", best + 20.0, "e")
	_expect(_shown() == [best, best + 5.0, best + 10.0, best + 10.0], "the board keeps the wrong times: %s" % [_shown()])
	const SLOT := "race_check"
	SaveGame.save(SLOT)
	_races._from_values({})
	_expect(_shown().is_empty(), "the board was not cleared")
	SaveGame.load_slot(SLOT)
	var loaded := _shown()
	_expect(_races._tracks["Sandbox"].board.rows[0]["name"] == "ZOE 1", "names are lost in a save")
	_expect(loaded.size() == 4 and is_equal_approx(loaded[0], best) and is_equal_approx(loaded[1], best + 5.0),
			"times are lost in a save: %s" % [loaded])
	DirAccess.remove_absolute(SaveGame.path_for(SLOT))


func _shown() -> Array[float]:
	var found: Array[float] = []
	for row in _races._tracks["Sandbox"].board.rows:
		found.append(row["seconds"])
	return found


func _add_player(peer_id: int) -> void:
	if multiplayer.is_server():
		$PlayerSpawner.spawn({ "peer_id": peer_id, "slot": $Players.get_child_count() })


func _create_player(data: Dictionary) -> Node:
	var player: CapsulePlayer = PLAYER.instantiate()
	player.name = str(data["peer_id"])
	player.peer_id = data["peer_id"]
	player.slot = data["slot"]
	player.position = Vector3(-37.0, 0.1, 18.0 + data["slot"] * 2.5)
	return player


func _flat(place: Vector3) -> Vector2:
	return Vector2(place.x, place.z)


func _until(condition: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + int(WAIT_SECONDS * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			return false
		await get_tree().process_frame
	return true


func _finish(problem: String) -> void:
	if not problem.is_empty():
		_problems.append(problem)
	print("race check: %s" % ("OK" if _problems.is_empty() else "FAILED, " + ", ".join(_problems)))
	get_tree().quit(0 if _problems.is_empty() else 1)
