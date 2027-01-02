class_name GroundMover
extends Node
## Walks and runs its parent over the land, and finds a way around water, cliffs and walls.
## The parent faces along -Z. Say where to go with [method go], as often as you like.

## The ways it considers, in degrees from where it wants to go.
const WAYS: Array[float] = [0.0, 25.0, -25.0, 50.0, -50.0, 75.0, -75.0, 100.0, -100.0, 130.0, -130.0, 180.0]
const LOOK_EVERY := 0.2
## What going back round the other side of something costs, in degrees.
const CHANGE_SIDE := 150.0

@export var grip := 12.0 ## How quickly the speed changes, in m/s².
@export var turn_speed := 5.0 ## In radians per second.
@export var steepest := 0.9 ## The steepest slope it takes. 1 is 45 degrees.
@export var wade_depth := 0.4 ## The deepest water it walks into, in metres.
@export var chest_height := 0.6 ## Lower things than this are no obstacle.

var around := Surroundings.new()
## How fast it goes right now, in m/s.
var pace := 0.0
## True when every way is closed.
var is_stuck := false

var _wanted := Vector3.FORWARD
var _wanted_pace := 0.0
var _way := Vector3.FORWARD
## The side on which it goes round something: 1 left, -1 right, 0 when the way is free.
var _side := 0.0
var _until_look := randf() * LOOK_EVERY


## Goes this way at this speed. With a speed of 0 it only turns.
func go(way: Vector3, speed: float) -> void:
	way.y = 0.0
	if way.length_squared() > 0.0001:
		_wanted = way.normalized()
	_wanted_pace = speed


func stop() -> void:
	_wanted = -(get_parent() as Node3D).global_basis.z
	_wanted_pace = 0.0


func _physics_process(delta: float) -> void:
	var body := get_parent() as Node3D
	_until_look -= delta
	if _wanted_pace <= 0.0:
		_way = _wanted
		is_stuck = false
	elif _until_look <= 0.0:
		_until_look = LOOK_EVERY
		_find_way(body)

	var ahead := -body.global_basis.z
	var turn := ahead.signed_angle_to(_way, Vector3.UP)
	body.rotate_y(clampf(turn, -turn_speed * delta, turn_speed * delta))
	# Slows down for sharp turns.
	var speed := 0.0 if is_stuck else _wanted_pace * clampf(1.3 - absf(turn) / 1.6, 0.15, 1.0)
	pace = move_toward(pace, speed, grip * delta)

	var next := body.global_position - body.global_basis.z * pace * delta
	if pace > 0.0 and (_is_too_deep(next, body.global_position) or _bumps_into_something(body)):
		# Stands still while it turns to a better way.
		pace = 0.0
		next = body.global_position
	next.y = around.height(next)
	body.global_position = next


func _bumps_into_something(body: Node3D) -> bool:
	var chest := body.global_position + Vector3.UP * chest_height
	return around.is_blocked(chest, chest - body.global_basis.z * (chest_height + pace * 0.05))


func _find_way(body: Node3D) -> void:
	var here := body.global_position
	var ahead := -body.global_basis.z
	var best := INF
	var side := 0.0
	is_stuck = true
	for degrees in WAYS:
		var way := _wanted.rotated(Vector3.UP, deg_to_rad(degrees))
		# Staying on course counts a little, so that it does not hesitate in front of a wall.
		var cost := absf(degrees) + rad_to_deg(ahead.angle_to(way)) * 0.3
		if signf(degrees) * _side < 0.0:
			cost += CHANGE_SIDE
		if cost < best and _is_clear(here, way):
			best = cost
			_way = way
			side = signf(degrees)
			is_stuck = false
	_side = side


func _is_clear(here: Vector3, way: Vector3) -> bool:
	# Looks further ahead when it is fast.
	var far := 1.5 + pace * 0.5
	for distance: float in [far * 0.5, far]:
		var place := here + way * distance
		if _is_too_deep(place, here) or around.slope(here, place) > steepest:
			return false
	var end := here + way * far
	end.y = around.height(end)
	var chest := Vector3.UP * chest_height
	return not around.is_blocked(here + chest, end + chest)


## Something that stands in deep water already may always go to where it is less deep.
func _is_too_deep(place: Vector3, here: Vector3) -> bool:
	var depth := around.depth(place)
	return depth > wade_depth and depth >= around.depth(here)
