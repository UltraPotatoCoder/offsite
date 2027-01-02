extends Node3D
## Rides the bike on the island, from the beach where the players start. The keys are the
## ones of the game, the number keys are in places.gd, and Esc frees the mouse. Needs the
## files that build/build_map.gd and build/build_bridges.gd make.
##
## With arguments after -- a test rides a road or a track by itself and prints what it found:
##   --ride=North Highway   a road, or a dirt bike track. --ride=all does every paved road
##   --speed=25             the most, in m/s. It is slower in corners
##   --laps=1               for a track
##   --pictures=<folder>    also saves a picture every 20 seconds
## Add --headless before the -- to ride without drawing, as fast as --fixed-fps 60 allows.

const Places := preload("res://modules/big_map/test/places.gd")
const Tracks := preload("res://modules/big_map/build/tracks.gd")
const STEP := 4.0 # metres between points of the line that the test follows
## How hard the test corners, in m/s². The banked corners of a track allow more.
const CORNERS := 4.5
const TRACK_CORNERS := 8.0

var _options: Dictionary[String, String] = {}
var _island := Island.new()
var _bike: Motorcycle
var _player: CapsulePlayer
## Where the player has to go once there is ground: x, z and the way to look in degrees.
var _going_to := Vector3.INF
var _waited := 0.0
## The height of the road there, which is above the ground on a bridge.
var _road_height := -INF

## The rides that are left, and the one that is going.
var _rides: Array[Dictionary] = []
var _ride: Dictionary = {}
var _at := 0
var _seconds := 0.0
var _stuck := 0.0
var _air := 0.0
var _found := {}
var _next_picture := 0.0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		_options[argument.trim_prefix("--").get_slice("=", 0)] = argument.get_slice("=", 1)
	if not Island.is_built():
		push_error("Build the island first: see modules/big_map/README.md")
		return
	var climate: Climate = preload("res://modules/climate/climate.tscn").instantiate()
	climate.hour = 10.0
	add_child(climate)
	add_child(_island)
	Motorcycle.water_height = _island.water_height
	Motorcycle.ground_kind = _island.ground_kind
	CapsulePlayer.water_height = _island.water_height
	_bike = preload("res://modules/motorcycle/motorcycle.tscn").instantiate()
	add_child(_bike)
	_player = preload("res://modules/player/capsule_player.tscn").instantiate()
	_player.name = "1"
	add_child(_player)
	_island.set_solid_around(_player)
	_go_to(Places.all()[0])
	if _options.has("ride"):
		_list_rides()
		_start_ride(0.0)
		Events.rider_thrown.connect(func(_id: int, speed: Vector3, _impact: float) -> void:
			_note("crashes", "at %d m with %d km/h" % [_metres(), roundi(speed.length() * 3.6)]))
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	var number := Places.asked_for(event)
	if number >= 0 and _going_to == Vector3.INF:
		_go_to(Places.all()[number])
	elif event.is_action_pressed("pause"):
		var free := Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if free else Input.MOUSE_MODE_VISIBLE


## Holds the player and the bike in the air until the ground below is there.
func _go_to(place: Vector3, road_height := -INF) -> void:
	_going_to = place
	_road_height = road_height
	_waited = 0.0
	_put(300.0)


func _put(height: float) -> void:
	var turn := Basis(Vector3.UP, -deg_to_rad(_going_to.z))
	var place := Transform3D(turn, Vector3(_going_to.x, height, _going_to.y))
	_bike.place_at(place)
	_bike.velocity = Vector3.ZERO
	if not _bike.is_ridden_by_me():
		_player.transform = Transform3D(turn, place.origin + turn * Vector3(-1.6, 0.2, 0.3))
		_player.velocity = Vector3.ZERO


func _physics_process(delta: float) -> void:
	if _going_to != Vector3.INF:
		_waited += delta
		var height := _island.ground.ground_height(Vector3(_going_to.x, 0.0, _going_to.y))
		var ready := not is_nan(height) and _island.is_settled() and _waited > 1.0
		_put(maxf(height, _road_height) if ready else 300.0)
		if ready:
			_going_to = Vector3.INF
	elif not _ride.is_empty():
		_follow(delta)


# ---------------------------------------------------------------- riding by itself

func _list_rides() -> void:
	var paths: MapPaths = load(Island.DATA + "paths.res")
	for road in paths.roads:
		if _options["ride"] != road["name"] and not (_options["ride"] == "all" and road["paved"] and not road.has("street")):
			continue
		var is_track := road.has("leans")
		var curve := Curve3D.new()
		for lap in int(_options.get("laps", "1")) if is_track else 1:
			for point: Vector3 in road["points"]:
				curve.add_point(point)
		var line := PackedVector3Array()
		for i in int(curve.get_baked_length() / STEP) + 1:
			line.append(curve.sample_baked(i * STEP))
		_rides.append({ "name": road["name"], "line": line, "track": is_track })
	if _rides.is_empty():
		push_error("There is no road called " + _options["ride"])
		get_tree().quit(1)


func _start_ride(metres: float) -> void:
	if metres == 0.0:
		_ride = _rides.pop_front()
		_found = { "crashes": [], "holes": [], "stuck": [], "jumps": [], "water": [], "speeds": PackedFloat32Array() }
		_seconds = 0.0
		_next_picture = 5.0
	var line: PackedVector3Array = _ride["line"]
	_at = clampi(int(metres / STEP), 0, line.size() - 3)
	var way := line[_at + 1] - line[_at]
	_stuck = 0.0
	_air = 0.0
	_player.set_physics_process(true)
	_go_to(Vector3(line[_at].x, line[_at].z, rad_to_deg(atan2(way.x, -way.z))), line[_at].y)


func _metres() -> float:
	return _at * STEP


func _note(kind: String, text: String) -> void:
	_found[kind].append(text)


func _follow(delta: float) -> void:
	if not _bike.is_ridden_by_me():
		# After a crash the player has to get up first.
		if not _player.is_down and _bike.rider_id == 0:
			if _found["crashes"].size() > _ride.get("again", 0):
				_ride["again"] = _found["crashes"].size()
				_start_ride(_metres() + 40.0)
			else:
				_bike.set_physics_process(false)
				_bike.ask_to_ride()
		return
	_seconds += delta
	if _bike.fuel < 1.0:
		_bike.add_fuel(100.0) # a tank only lasts about 17 km
	var line: PackedVector3Array = _ride["line"]
	var here := Vector2(_bike.global_position.x, _bike.global_position.z)
	while _at < line.size() - 2 and here.distance_squared_to(_flat(line[_at + 1])) < here.distance_squared_to(_flat(line[_at])):
		_at += 1
	if _at >= line.size() - 4:
		_report()
		return
	var speed := maxf(_bike.get_speed(), 0.0)
	_found["speeds"].append(speed)
	_stuck = _stuck + delta if speed < 1.5 else 0.0
	if _stuck > 4.0 or here.distance_to(_flat(line[_at])) > 40.0:
		_note("stuck", "at %d m (%d, %d)" % [_metres(), here.x, here.y])
		_start_ride(_metres() + 60.0)
		return
	if _bike.global_position.y < _island.ground_height(_bike.global_position) - 3.0:
		_note("holes", "fell through the ground at %d m (%d, %d)" % [_metres(), here.x, here.y])
		_start_ride(_metres() + 20.0)
		return
	if _bike.is_on_ground():
		if _air > 0.5:
			_note("jumps", "%.1f s before %d m" % [_air, _metres()])
		_air = 0.0
	else:
		_air += delta
	if _bike.global_position.y < _island.water_height(_bike.global_position) - 0.3:
		if _found["water"].is_empty() or not _found["water"][-1].begins_with("%d00" % int(_metres() / 100.0)):
			_note("water", "%d00 m" % int(_metres() / 100.0))

	var ahead := _at + 1
	while ahead < line.size() - 1 and here.distance_to(_flat(line[ahead])) < 4.0 + speed * 0.4:
		ahead += 1
	var gap := _flat(line[ahead]) - here
	var forward := -_bike.global_basis.z
	var bend := 2.0 * gap.dot(Vector2(-forward.z, forward.x).normalized()) / maxf(gap.length_squared(), 1.0)
	var steer := clampf(bend * speed * speed / maxf(minf(speed * speed / 2.2, 14.0), 0.5), -1.0, 1.0)
	# The sharpest bend within braking distance sets the speed.
	var wanted := float(_options.get("speed", "25"))
	var hold := TRACK_CORNERS if _ride["track"] else CORNERS
	for k in range(_at, mini(_at + int(speed * speed / 12.0 / STEP) + 4, line.size() - 5)):
		var a := _flat(line[k + 2]) - _flat(line[k])
		var b := _flat(line[k + 4]) - _flat(line[k + 2])
		var curve := absf(a.angle_to(b)) / maxf(a.length(), 1.0)
		wanted = minf(wanted, sqrt(hold / maxf(curve, 0.0001) + 2.0 * 5.0 * maxf((k - _at - 1) * STEP, 0.0)))
	_bike.drive(clampf((wanted - speed) * 0.6, -1.0, 1.0), steer, false, delta)
	if _options.has("pictures") and _seconds > _next_picture:
		_next_picture += 20.0
		get_viewport().get_texture().get_image().save_png(
				"%s/%s_%d.png" % [_options["pictures"], _ride["name"].to_snake_case(), _metres()])


func _flat(place: Vector3) -> Vector2:
	return Vector2(place.x, place.z)


func _report() -> void:
	var speeds: PackedFloat32Array = _found["speeds"]
	var sum := 0.0
	var most := 0.0
	for speed in speeds:
		sum += speed
		most = maxf(most, speed)
	print("RIDE %s: %.1f km in %d s, %d km/h on average, %d at most" % [_ride["name"],
			_metres() / 1000.0, _seconds, roundi(sum / maxi(speeds.size(), 1) * 3.6), roundi(most * 3.6)])
	for kind: String in ["crashes", "holes", "stuck", "water", "jumps"]:
		if not _found[kind].is_empty():
			print("  %s: %d. %s" % [kind, _found[kind].size(), ", ".join(_found[kind])])
	if _rides.is_empty():
		get_tree().quit()
		return
	# Off the bike and on again, which also puts it upright.
	_start_ride(0.0)
