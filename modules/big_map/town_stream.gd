class_name TownStream
extends Node3D
## Puts the buildings of the cities and villages around the camera, a few at a time, and
## takes them away again when they are far off.

## Where a building can be, and the first folder that has it counts.
const FOLDERS: Array[String] = ["res://modules/places/", "res://modules/art/structures/"]
## What stands there as long as a building is not made yet.
const STAND_INS := {
	"small_station": "fuel_station", "big_station": "fuel_station", "workshop": "shop",
	"supermarket": "shop", "police_station": "office",
}
## How far away each thing shows up, in metres. Everything else is a building of this far.
const FAR := 1100.0
const REACH := { "tower": 4000.0, "ruined_tower": 4000.0, "office": 2400.0, "flats": 1800.0, "long_flats": 1800.0,
		"car": 330.0, "van": 330.0, "bus": 450.0, "lamp_post": 260.0 }
const LATER := 1.15 # taken away this much further off, so that nothing comes and goes
const SQUARE := 256.0
const NEAR := 200.0
const LOOK_EVERY := 0.4
const MOST_PER_FRAME_MS := 2.0

var _squares: Dictionary[Vector2i, Array] = {}
var _shown: Dictionary[Dictionary, Node3D] = {}
var _waiting: Array[Dictionary] = []
var _next_look := 0.0
var _is_near_ready := false


func _init(towns: MapTowns = null) -> void:
	if towns == null:
		return
	for thing in towns.plots + towns.things:
		var scene := _scene_of(thing["what"])
		if scene.is_empty():
			continue
		var at: Vector3 = thing["at"]
		var own := { "scene": scene, "at": at, "turn": thing["turn"], "reach": REACH.get(thing["what"], FAR) }
		var square := Vector2i((Vector2(at.x, at.z) / SQUARE).floor())
		if not _squares.has(square):
			_squares[square] = []
		_squares[square].append(own)


## If everything close to the camera is there.
func is_settled() -> bool:
	return _is_near_ready


func _process(delta: float) -> void:
	_next_look -= delta
	if _next_look <= 0.0:
		_next_look = LOOK_EVERY
		_look_around()
	var start := Time.get_ticks_usec()
	while not _waiting.is_empty() and Time.get_ticks_usec() - start < MOST_PER_FRAME_MS * 1000.0:
		_show(_waiting.pop_back())
	var camera := get_viewport().get_camera_3d()
	_is_near_ready = camera != null and (_waiting.is_empty()
			or _gap(_waiting.back(), Vector2(camera.global_position.x, camera.global_position.z)) > NEAR)


func _look_around() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var here := Vector2(camera.global_position.x, camera.global_position.z)
	for thing: Dictionary in _shown.keys():
		if _gap(thing, here) > thing["reach"] * LATER:
			_shown[thing].queue_free()
			_shown.erase(thing)
	_waiting.clear()
	for square in _squares:
		var nearest := here.clamp(Vector2(square) * SQUARE, Vector2(square + Vector2i.ONE) * SQUARE)
		if nearest.distance_to(here) > 4000.0:
			continue
		for thing: Dictionary in _squares[square]:
			if not _shown.has(thing) and _gap(thing, here) < thing["reach"]:
				_waiting.append(thing)
	# The nearest last, because they are taken from the end.
	_waiting.sort_custom(func(one: Dictionary, other: Dictionary) -> bool: return _gap(one, here) > _gap(other, here))


func _gap(thing: Dictionary, here: Vector2) -> float:
	return here.distance_to(Vector2(thing["at"].x, thing["at"].z))


func _show(thing: Dictionary) -> void:
	var node: Node3D = (load(thing["scene"]) as PackedScene).instantiate()
	node.transform = Transform3D(Basis(Vector3.UP, thing["turn"]), thing["at"])
	add_child(node)
	_shown[thing] = node


static func _scene_of(what: String) -> String:
	for named: String in [what, STAND_INS.get(what, what)]:
		for folder in FOLDERS:
			if ResourceLoader.exists(folder + named + ".tscn"):
				return folder + named + ".tscn"
	return ""
