class_name LapClock
extends RefCounted
## Times one rider on one track. It knows nothing about the rest of the game: it is told
## where the rider is, and says what happened.
##
## Points along the track have to be passed in the right order, so nobody can take a
## shortcut. Crossing the line starts a lap, and the next time it also ends one.

enum Result { NOTHING, STARTED, FINISHED, CUT, STOPPED }

const CHECKPOINT_EVERY := 40.0
## How far beside the track still counts, in metres.
const BESIDE := 3.0
## Further than this between two moves is not riding, but being put somewhere else.
const JUMP := 15.0
## Too far above or below the line to be crossing it.
const LINE_HEIGHT := 12.0
## A lap is given up this far from the next checkpoint, or after this long.
const LOST_METRES := 200.0
const LOST_SECONDS := 900.0

var is_running := false
## Seconds since the line in this lap, and the time of the last whole one.
var seconds := 0.0
var last_lap := 0.0
## The length of the track in metres.
var length := 0.0

var _line: Vector3
var _forward: Vector2
var _reach: float
var _checkpoints := PackedVector2Array()
var _next := 0
var _before := Vector3.INF


## [param points] go once around, in the riding direction, and the first one is the start line.
func _init(points: PackedVector3Array, half_width: float) -> void:
	_line = points[0]
	_forward = _flat(points[1] - points[0]).normalized()
	_reach = half_width + BESIDE
	var since := 0.0
	for i in points.size():
		var step := _flat(points[i]).distance_to(_flat(points[(i + 1) % points.size()]))
		if since >= CHECKPOINT_EVERY:
			_checkpoints.append(_flat(points[i]))
			since = 0.0
		since += step
		length += step
	# One right before the line would be passed together with it.
	if not _checkpoints.is_empty() and _checkpoints[-1].distance_to(_flat(_line)) < CHECKPOINT_EVERY / 2.0:
		_checkpoints.remove_at(_checkpoints.size() - 1)


## The rider is now at [param place], [param delta] seconds after the last time.
func move(place: Vector3, delta: float) -> Result:
	var from := _before
	_before = place
	if from == Vector3.INF or from.distance_to(place) > JUMP:
		return wait(delta)
	var here := _flat(place)
	var result := Result.NOTHING
	var behind := _forward.dot(_flat(from - _line))
	var ahead := _forward.dot(_flat(place - _line))
	if (behind < 0.0) != (ahead < 0.0) and _is_at_line(place):
		# The line was crossed somewhere between the two moves.
		var part := behind / (behind - ahead)
		if ahead >= 0.0:
			result = _cross(delta * part)
			seconds = -delta * part
		elif is_running:
			is_running = false
			return Result.STOPPED
	if is_running:
		if _next < _checkpoints.size() and here.distance_to(_checkpoints[_next]) < _reach:
			_next += 1
		if here.distance_to(_goal()) > LOST_METRES:
			is_running = false
			return Result.STOPPED
	var waited := wait(delta)
	return waited if result == Result.NOTHING else result


## The clock goes on, but the rider is not on a bike.
func wait(delta: float) -> Result:
	if not is_running:
		return Result.NOTHING
	seconds += delta
	if seconds > LOST_SECONDS:
		is_running = false
		return Result.STOPPED
	return Result.NOTHING


## The rider got off, or was put somewhere else. The next place is not compared with the last.
func lose_sight() -> void:
	_before = Vector3.INF


func stop() -> void:
	is_running = false
	lose_sight()


func _cross(until_line: float) -> Result:
	var result := Result.STARTED
	if is_running:
		result = Result.FINISHED if _next == _checkpoints.size() else Result.CUT
		last_lap = seconds + until_line
	is_running = true
	_next = 0
	return result


func _goal() -> Vector2:
	return _checkpoints[_next] if _next < _checkpoints.size() else _flat(_line)


func _is_at_line(place: Vector3) -> bool:
	return absf(_forward.cross(_flat(place - _line))) < _reach and absf(place.y - _line.y) < LINE_HEIGHT


static func _flat(place: Vector3) -> Vector2:
	return Vector2(place.x, place.z)


## Such as 1:23.45.
static func as_text(time: float) -> String:
	var hundredths := roundi(time * 100.0)
	return "%d:%02d.%02d" % [hundredths / 6000, hundredths / 100 % 60, hundredths % 100]
