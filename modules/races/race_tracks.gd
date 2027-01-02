class_name RaceTracks
extends Node3D
## Start lines with a gate and a scoreboard, for any track that goes round in a loop.
##
## Your PC times your own laps, because it also moves your bike. The host keeps the best
## time of every rider, and sends the boards to everyone.

const GATE := preload("res://modules/places/kit/built/race_gate.tscn")
const BOARD := preload("res://modules/places/kit/built/race_board.tscn")
## The board stands this far beyond the edge of the track and past the line, on the left.
const BOARD_BESIDE := 7.5
const BOARD_PAST := 8.0
## How far it is turned from facing the line towards the track.
const BOARD_TURN := 0.6
const STRIPE_SQUARE := 0.6
const STRIPE_ABOVE := 0.04
const STRIPE_SEEN_FROM := 150.0
## Clocks look for a rider who starts only this close to the line.
const NEAR_LINE := 60.0
## Nobody is faster than this on average, in m/s, so the host does not believe it.
const TOO_FAST := 40.0
## A lap ends after this long without getting back on a bike.
const OFF_BIKE_SECONDS := 60.0

## Tells how high the ground is at a position. Without it the start line is taken as flat.
var ground_height := Callable()
## Who the player on this PC is, always the same for the same person. Empty takes the id that
## belongs to this PC, so two windows on one PC count as one rider.
var rider_id := ""
## What the boards call the player on this PC. They choose it at any board, and it is kept in
## [member name_file]. Empty takes the name of their Windows account, until Step 16 can use
## the Steam name.
var rider_name := ""
var name_file := "user://rider_name.txt"

## Everything about each track, by its name.
var _tracks: Dictionary[String, Track] = {}
## The number each rider has on the boards, by their id. Only the host knows the ids.
var _numbers: Dictionary[String, int] = {}
## The name of each rider, by their id. Only on the host.
var _names: Dictionary[String, String] = {}
## Where the player on this PC sits, or null when they are not riding.
var _seat: Node3D
var _off_bike := 0.0

@onready var _display: LapDisplay = $LapDisplay
@onready var _name_screen: NameScreen = $NameScreen


class Track:
	var line: Vector3
	var clock: LapClock
	var board: TimeBoard
	## The best time in seconds of every rider, by their id. Only on the host.
	var times: Dictionary[String, float] = {}


func _ready() -> void:
	# After the bike, so that it is timed where it is now.
	process_priority = 1
	set_process(false)
	Events.ride_started.connect(_on_ride_started)
	Events.ride_ended.connect(_on_ride_ended)
	Events.player_joined.connect(_on_player_joined)
	if FileAccess.file_exists(name_file):
		rider_name = FileAccess.get_file_as_string(name_file).strip_edges()
	_name_screen.chosen.connect(_choose_name)
	SaveGame.register_section(&"races", _to_values, _from_values)
	TestMenu.add_button(self, "Races", "Clear all lap times", func() -> void: _ask_to_clear.rpc_id(1))
	TestMenu.add_button(self, "Races", "Add a made-up time", func() -> void: _ask_to_make_up.rpc_id(1))


func _exit_tree() -> void:
	SaveGame.unregister_section(&"races")


## Adds every dirt bike track among the roads of a [MapPaths]. Only those lean in corners.
func add_tracks_of(roads: Array[Dictionary]) -> void:
	for road in roads:
		if road.has("leans"):
			var points: PackedVector3Array = road["points"]
			# The line can be a little further along than the first point.
			var start: int = road.get("start", 0)
			add_track(road["name"], points.slice(start) + points.slice(0, start), road["width"])


## [param points] go once around in the riding direction, and the first one is the start line.
## Do this on every PC, before anybody joins. The name also finds the times in a save.
func add_track(track_name: String, points: PackedVector3Array, half_width: float) -> void:
	var track := Track.new()
	track.line = points[0]
	track.clock = LapClock.new(points, half_width)
	_tracks[track_name] = track

	var forward := (points[1] - points[0]) * Vector3(1, 0, 1)
	var start := Transform3D(Basis.looking_at(forward), points[0])
	var gate: Node3D = GATE.instantiate()
	gate.transform = start
	gate.position.y = _ground(points[0])
	add_child(gate)
	_add_stripe(start, half_width)

	track.board = TimeBoard.new()
	track.board.add_child(BOARD.instantiate())
	track.board.transform = start * Transform3D(Basis(Vector3.UP, BOARD_TURN),
			Vector3(-half_width - BOARD_BESIDE, 0.0, -BOARD_PAST))
	track.board.position.y = _ground(track.board.position)
	track.board.show_title(track_name)
	track.board.handle.used.connect(func(_peer_id: int) -> void: _name_screen.open(TimeBoard.as_name(_my_name())))
	add_child(track.board)
	_refresh(track_name)


func _process(delta: float) -> void:
	var is_riding := is_instance_valid(_seat)
	_off_bike = 0.0 if is_riding else _off_bike + delta
	var running := ""
	for track_name in _tracks:
		var track := _tracks[track_name]
		var clock := track.clock
		if not is_riding:
			clock.wait(delta)
			if _off_bike > OFF_BIKE_SECONDS:
				clock.stop()
		elif clock.is_running or _seat.global_position.distance_squared_to(track.line) < NEAR_LINE * NEAR_LINE:
			match clock.move(_seat.global_position, delta):
				LapClock.Result.FINISHED:
					_display.show_result("%s  Lap done" % LapClock.as_text(clock.last_lap))
					_report_lap.rpc_id(1, track_name, clock.last_lap, _my_id(), _my_name())
				LapClock.Result.CUT:
					_display.show_result("Lap not counted: you missed a part of the track")
				LapClock.Result.STOPPED:
					_display.show_result("Lap stopped")
		else:
			clock.lose_sight()
		if clock.is_running:
			running = track_name
	if running.is_empty():
		_display.hide_lap()
	else:
		_display.show_lap(running, _tracks[running].clock.seconds)
	set_process(is_riding or not running.is_empty())


func _on_ride_started(peer_id: int, seat: Node3D, _holds: Array[Node3D]) -> void:
	if peer_id == multiplayer.get_unique_id() and seat != _seat:
		_seat = seat
		_lose_sight()
		set_process(true)


func _on_ride_ended(peer_id: int, _exit: Transform3D) -> void:
	if peer_id == multiplayer.get_unique_id():
		_seat = null
		_lose_sight()


func _lose_sight() -> void:
	for track: Track in _tracks.values():
		track.clock.lose_sight()


func _ground(place: Vector3) -> float:
	return ground_height.call(place) if ground_height.is_valid() else place.y


## Black and white squares across the track, which follow the ground.
func _add_stripe(start: Transform3D, half_width: float) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	var across := roundi(half_width * 2.0 / STRIPE_SQUARE)
	for column in across:
		for row in 2:
			surface.set_color(Color("2b2c2d") if (column + row) % 2 else Color("e6dcc4"))
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var place := start * Vector3((column + corner.x - across / 2.0) * STRIPE_SQUARE, 0.0, (row + corner.y - 1.0) * STRIPE_SQUARE)
				place.y = _ground(place) + STRIPE_ABOVE
				surface.add_vertex(place - start.origin)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.9
	var stripe := MeshInstance3D.new()
	stripe.mesh = surface.commit()
	stripe.material_override = material
	stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stripe.visibility_range_end = STRIPE_SEEN_FROM
	stripe.position = start.origin
	add_child(stripe)


# --- Times, kept by the host --------------------------------------------------------

## Stays the same between sessions once Step 5 is in the game. Until then nothing is saved,
## so the number of this session is enough.
func _my_id() -> String:
	if not rider_id.is_empty():
		return rider_id
	if SaveGame.has_method(&"my_id"):
		return SaveGame.call(&"my_id")
	return str(multiplayer.get_unique_id())


func _my_name() -> String:
	if not rider_name.is_empty():
		return rider_name
	return OS.get_environment("USERNAME" if OS.has_feature("windows") else "USER")


## An empty name goes back to the one of the account.
func _choose_name(text: String) -> void:
	rider_name = TimeBoard.as_name(text)
	var file := FileAccess.open(name_file, FileAccess.WRITE)
	if file != null:
		file.store_string(rider_name)
	_report_name.rpc_id(1, _my_id(), _my_name())


@rpc("any_peer", "call_local", "reliable")
func _report_name(id: String, called: String) -> void:
	if multiplayer.is_server():
		_set_name(id, TimeBoard.as_name(called))


## Riders without a name get a number.
func _name_of(id: String) -> String:
	return _names.get(id, "RIDER %d" % _numbers[id])


@rpc("any_peer", "call_local", "reliable")
func _report_lap(track_name: String, seconds: float, id: String, called: String) -> void:
	if not multiplayer.is_server() or not _tracks.has(track_name):
		return
	var track := _tracks[track_name]
	if not is_finite(seconds) or seconds < track.clock.length / TOO_FAST:
		return
	var before: float = track.times.get(id, 0.0)
	_keep(track_name, seconds, id)
	_set_name(id, TimeBoard.as_name(called))
	var is_fastest: bool = track.times.values().min() == seconds
	_receive_result.rpc_id(multiplayer.get_remote_sender_id(), seconds, before, is_fastest)


func _keep(track_name: String, seconds: float, id: String) -> void:
	var times := _tracks[track_name].times
	if not _numbers.has(id):
		_numbers[id] = _numbers.size() + 1
	if seconds < times.get(id, INF):
		times[id] = seconds
		_refresh(track_name)


## A new name goes on every board where the rider has a time.
func _set_name(id: String, called: String) -> void:
	if called.is_empty() or _names.get(id, "") == called:
		return
	_names[id] = called
	for track_name in _tracks:
		if _tracks[track_name].times.has(id):
			_refresh(track_name)


## Shows the board here, and sends it to one player, or to everybody with 0.
func _refresh(track_name: String, peer_id := 0) -> void:
	if not multiplayer.is_server():
		return
	var times := _tracks[track_name].times
	var ids := times.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return times[a] < times[b])
	var names := PackedStringArray()
	var best := PackedFloat64Array()
	for id: String in ids.slice(0, TimeBoard.ROWS):
		names.append(_name_of(id))
		best.append(times[id])
	if peer_id != 0:
		_receive_board.rpc_id(peer_id, track_name, names, best)
		return
	_receive_board(track_name, names, best)
	if not multiplayer.get_peers().is_empty():
		_receive_board.rpc(track_name, names, best)


@rpc("authority", "call_remote", "reliable")
func _receive_board(track_name: String, names: PackedStringArray, best: PackedFloat64Array) -> void:
	if not _tracks.has(track_name):
		return
	var rows: Array[Dictionary] = []
	for i in names.size():
		rows.append({ "name": names[i], "seconds": best[i] })
	_tracks[track_name].board.show_rows(rows)


## The host answers the rider. [param before] is their old best time, or 0.
@rpc("authority", "call_local", "reliable")
func _receive_result(seconds: float, before: float, is_fastest: bool) -> void:
	var text := "Your first time here"
	if is_fastest:
		text = "Fastest of everyone!"
	elif before > 0.0 and seconds < before:
		text = "Your best, by %.2f" % (before - seconds)
	elif before > 0.0:
		text = "%.2f behind your best" % (seconds - before)
	_display.show_result("%s  %s" % [LapClock.as_text(seconds), text])


func _on_player_joined(peer_id: int) -> void:
	if multiplayer.is_server():
		for track_name in _tracks:
			_refresh(track_name, peer_id)


@rpc("any_peer", "call_local", "reliable")
func _ask_to_clear() -> void:
	if multiplayer.is_server():
		_from_values({})


## Somebody who is not there, one more each time, to see how a full board looks.
@rpc("any_peer", "call_local", "reliable")
func _ask_to_make_up() -> void:
	if multiplayer.is_server():
		var id := "made up %d" % _numbers.size()
		for track_name in _tracks:
			_keep(track_name, _tracks[track_name].clock.length / randf_range(12.0, 18.0), id)


func _to_values() -> Dictionary:
	var times := {}
	for track_name in _tracks:
		times[track_name] = _tracks[track_name].times
	return { "numbers": _numbers, "names": _names, "times": times }


func _from_values(values: Dictionary) -> void:
	_numbers.assign(values.get("numbers", {}))
	_names.assign(values.get("names", {}))
	var times: Dictionary = values.get("times", {})
	for track_name in _tracks:
		_tracks[track_name].times.assign(times.get(track_name, {}))
		_refresh(track_name)
