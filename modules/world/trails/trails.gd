extends Node3D
## Dust behind the wheels, and the marks they leave on the ground.
##
## Bikes announce their wheels on Events on every PC, so nothing here goes over the
## network. Both lists have a fixed length: the newest one replaces the oldest.

const PUFFS := 384
const MARKS := 6144
## Dust further from the camera than this is not made. Marks always are, because somebody
## can ride there later.
const DUST_REACH := 220.0
const TYRE_WIDTH := 0.13
## A mark is a chain of straight pieces, between these lengths. Curves get short ones.
const SHORTEST := 0.3
const LONGEST := 2.5
const SHARPEST := 0.05
## A wheel that moves further than this in one frame was put somewhere else.
const JUMP := 8.0
## A track carries on over hops that are shorter than this.
const HOP_SECONDS := 0.2
## The path of a front wheel is remembered in steps of this size, until the rear wheel has
## passed. Tracks that are MOST_APART or more do not touch.
const PATH_STEP := 0.1
const PATH_LENGTH := 40
const MOST_APART := 1.0
## How far a wheel has to be above the terrain to be on a bridge.
const BRIDGE_HEIGHT := 0.3
const ASPHALT := 8
## How far the camera moves before the picture for the grass follows it, in metres.
const PICTURE_STEP := 4.0

## What each kind of ground does, in the order of the terrain's textures.
## "dust" is its colour, "amount" how much there is from 0 to 1, "size" how wide a puff
## gets in metres, and "seconds" how long it hangs there. "mark" is what the ground's colour
## is multiplied with, and "depth" how deep the groove looks. Soft ground shows clear tracks,
## and grass and stone only faint ones. A sliding tyre leaves up to twice as much.
const GROUNDS: Array[Dictionary] = [
	{ "dust": Color("c2b67c"), "amount": 0.35, "size": 1.0, "seconds": 1.8, "mark": Color(0.74, 0.77, 0.67), "depth": 0.1 },
	{ "dust": Color("a8855a"), "amount": 0.45, "size": 1.0, "seconds": 1.8, "mark": Color(0.66, 0.63, 0.60), "depth": 0.4 },
	{ "dust": Color("cfa572"), "amount": 0.85, "size": 1.4, "seconds": 2.8, "mark": Color(0.56, 0.50, 0.45), "depth": 0.9 },
	{ "dust": Color("c4c2b2"), "amount": 0.35, "size": 1.0, "seconds": 1.8, "mark": Color(0.90, 0.90, 0.90), "depth": 0.0 },
	{ "dust": Color("eccb90"), "amount": 1.00, "size": 1.7, "seconds": 3.2, "mark": Color(0.64, 0.54, 0.44), "depth": 1.2 },
	{ "dust": Color("e58a4a"), "amount": 0.85, "size": 1.5, "seconds": 2.8, "mark": Color(0.85, 0.82, 0.80), "depth": 0.1 },
	{ "dust": Color("7c6248"), "amount": 0.20, "size": 0.7, "seconds": 1.0, "mark": Color(0.48, 0.45, 0.42), "depth": 1.2 },
	{ "dust": Color(1.10, 1.12, 1.16), "amount": 1.00, "size": 1.5, "seconds": 2.4, "mark": Color(0.48, 0.56, 0.68), "depth": 1.2 },
	{ "dust": Color("c2bbae"), "amount": 0.30, "size": 1.0, "seconds": 1.8, "mark": Color(0.86, 0.86, 0.86), "depth": 0.0 },
	{ "dust": Color("d1c2a2"), "amount": 0.70, "size": 1.2, "seconds": 2.4, "mark": Color(0.80, 0.79, 0.78), "depth": 0.2 },
	{ "dust": Color("e3c070"), "amount": 0.70, "size": 1.3, "seconds": 2.4, "mark": Color(0.78, 0.74, 0.68), "depth": 0.2 },
	{ "dust": Color("d6d1c0"), "amount": 0.70, "size": 1.3, "seconds": 2.4, "mark": Color(0.88, 0.88, 0.88), "depth": 0.0 },
]
## Looks like no mark at all. Tracks start and end with it.
const CLEAN := Color(1.0, 1.0, 1.0, 0.0)
## A sliding tyre leaves this much more than a rolling one.
const SLIDE_MARK := 0.8
## The front wheel's track is far away from here.
const NOTHING_UNDER := Vector2(MOST_APART, 0.0)

@export var world: World
@export var grass: Node3D

var _clock := 0.0
var _next_puff := 0
var _next_mark := 0
var _trails: Dictionary[Node3D, Trail] = {}

@onready var _puffs: MultiMesh = $Dust.multimesh
@onready var _dust: ShaderMaterial = $Dust.material_override
@onready var _marks: MultiMesh = $Marks.multimesh
@onready var _looks: Array[ShaderMaterial] = [$Marks.material_override, $FromAbove/Pressed.material_override]


## What one wheel is doing right now.
class Trail:
	var last: Vector3
	var seen := 0.0
	## The kind of ground with the most of it here.
	var kind := 0
	var puffs_due := 0.0
	## Where this wheel went, oldest first, with how much it slid there as the fourth number.
	## Only kept for front wheels.
	var path: Array[Vector4] = []
	## The front wheel that this one follows.
	var leader: Trail
	## Where the newest piece of the track starts, how it looks there, and what the front
	## wheel left there.
	var from: Vector3
	var look_from := CLEAN
	var under_from := NOTHING_UNDER
	## The newest piece, which still grows with the wheel. -1 when it has yet to start.
	var piece := -1
	## The finished piece before it, and the direction that one had.
	var piece_before := -1
	var direction := Vector3.ZERO
	## How far this wheel has rolled, for a tread that carries on from piece to piece.
	var rolled := 0.0


func _ready() -> void:
	_puffs.instance_count = PUFFS
	_marks.instance_count = MARKS
	for i in PUFFS:
		_puffs.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	for i in MARKS:
		_marks.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	for look in _looks:
		look.set_shader_parameter("pieces", MARKS)
	Events.wheel_rolled.connect(_on_wheel_rolled)


func _process(delta: float) -> void:
	_clock += delta
	_dust.set_shader_parameter("now", _clock)
	for wheel in _trails.keys():
		if not is_instance_valid(wheel) or _clock - _trails[wheel].seen > HOP_SECONDS:
			_fade_out(_trails[wheel])
			_trails.erase(wheel)
	_press_grass()


## Shows the grass where the marks around the camera are.
func _press_grass() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var above: Camera3D = $FromAbove/Camera
	var middle := camera.global_position.snappedf(PICTURE_STEP)
	if _trails.is_empty() and middle.x == above.position.x and middle.z == above.position.z:
		return
	above.position = Vector3(middle.x, above.position.y, middle.z)
	$FromAbove.render_target_update_mode = SubViewport.UPDATE_ONCE
	grass.press_down($FromAbove.get_texture(), Vector3(middle.x, middle.z, above.size))


func _on_wheel_rolled(wheel: Node3D, place: Vector3, up: Vector3, speed: Vector3, slip: float, leader: Node3D) -> void:
	if world.water_height(place) > place.y + 0.03:
		return
	var trail: Trail = _trails.get(wheel)
	if trail == null or trail.last.distance_to(place) > JUMP:
		if trail != null:
			_fade_out(trail)
		trail = Trail.new()
		trail.from = place
		trail.last = place
		_trails[wheel] = trail
	trail.seen = _clock
	var look := _look_at(trail, place, slip)
	if leader == null:
		_remember(trail, place, slip)
	else:
		trail.leader = _trails.get(leader, trail.leader)
	_draw_mark(trail, place, up, look, slip)
	_raise_dust(trail, place, up, speed, slip)
	trail.last = place


## How a mark looks at a place: what to multiply the ground with, and the depth in alpha.
## Where two kinds of ground blend, so do their marks.
func _look_at(trail: Trail, place: Vector3, slip: float) -> Color:
	var found := world.terrain.data.get_texture_id(place)
	if is_nan(found.x) or place.y > world.ground_height(place) + BRIDGE_HEIGHT:
		found = Vector3(ASPHALT, ASPHALT, 0.0)
	trail.kind = int(found.y if found.z > 0.5 else found.x)
	var under := GROUNDS[int(found.x)]
	var over := GROUNDS[int(found.y)]
	var look: Color = under["mark"].lerp(over["mark"], found.z)
	look.a = lerpf(under["depth"], over["depth"], found.z)
	var more := 1.0 + SLIDE_MARK * slip
	return Color(pow(look.r, more), pow(look.g, more), pow(look.b, more), minf(look.a * more, 2.0))


# --- Marks --------------------------------------------------------------------------

func _remember(trail: Trail, place: Vector3, slip: float) -> void:
	if trail.path.is_empty() or _place_of(trail.path.back()).distance_to(place) > PATH_STEP:
		trail.path.append(Vector4(place.x, place.y, place.z, slip))
		if trail.path.size() > PATH_LENGTH:
			trail.path.pop_front()


func _place_of(step: Vector4) -> Vector3:
	return Vector3(step.x, step.y, step.z)


## What the front wheel left next to a place: how far to the right its track is, and how
## strong that track is compared with the one the rear wheel makes now.
func _under(front: Trail, place: Vector3, direction: Vector3, side: Vector3, slip: float) -> Vector2:
	if front == null:
		return NOTHING_UNDER
	for i in range(front.path.size() - 1, 0, -1):
		var ahead := (_place_of(front.path[i]) - place).dot(direction)
		var behind := (_place_of(front.path[i - 1]) - place).dot(direction)
		if ahead > 0.0 and behind <= 0.0:
			var there := front.path[i - 1].lerp(front.path[i], -behind / (ahead - behind))
			return Vector2(clampf((_place_of(there) - place).dot(side), -MOST_APART, MOST_APART),
					(1.0 + SLIDE_MARK * there.w) / (1.0 + SLIDE_MARK * slip))
	return NOTHING_UNDER


func _draw_mark(trail: Trail, place: Vector3, up: Vector3, look: Color, slip: float) -> void:
	var length := trail.from.distance_to(place)
	if length < 0.02:
		return
	var direction := (place - trail.from) / length
	if trail.piece < 0:
		trail.piece = _next_mark
		_next_mark = (_next_mark + 1) % MARKS
		for material in _looks:
			material.set_shader_parameter("oldest", _next_mark)
	# A very short piece has no clear direction yet.
	var steady := trail.direction if length < SHORTEST / 2.0 and trail.piece_before >= 0 else direction
	var under := _under(trail.leader, place, steady, steady.cross(up).normalized(), slip)
	_place_piece(trail, place, direction, up, look, under)
	var bend := trail.direction.angle_to(direction) if trail.piece_before >= 0 else 0.0
	var change := absf(look.g - trail.look_from.g)
	var spread := absf(under.x - trail.under_from.x)
	if length > LONGEST or length > SHORTEST and (bend > SHARPEST or change > 0.1 or spread > 0.03):
		# This piece is finished, so the next one starts here.
		trail.piece_before = trail.piece
		trail.piece = -1
		trail.direction = direction
		trail.from = place
		trail.look_from = look
		trail.under_from = under
		trail.rolled = fmod(trail.rolled + length, 32.0)


## Stretches the newest piece up to the wheel. Pieces meet halfway around the bend, and the
## look changes gradually from one end to the other.
func _place_piece(trail: Trail, to: Vector3, direction: Vector3, up: Vector3, look: Color, under: Vector2) -> void:
	var side := direction.cross(up).normalized()
	_marks.set_instance_transform(trail.piece, Transform3D(
			Basis(side * TYRE_WIDTH, side.cross(direction), direction * trail.from.distance_to(to)), (trail.from + to) / 2.0))
	var corner := 0.0
	if trail.piece_before >= 0:
		corner = tan(clampf(trail.direction.signed_angle_to(direction, up), -1.5, 1.5) / 2.0)
		var before := _marks.get_instance_custom_data(trail.piece_before)
		before.g = corner
		_marks.set_instance_custom_data(trail.piece_before, before)
	_marks.set_instance_custom_data(trail.piece, Color(corner, 0.0, trail.rolled,
			_pair(trail.under_from.x + MOST_APART, under.x + MOST_APART)))
	_marks.set_instance_color(trail.piece, Color(_pack(trail.look_from), _pack(look),
			_pair(trail.look_from.a, look.a), _pair(trail.under_from.y, under.y)))


## Ends a track softly, where the wheel left the ground.
func _fade_out(trail: Trail) -> void:
	var piece := trail.piece if trail.piece >= 0 else trail.piece_before
	if piece >= 0:
		var looks := _marks.get_instance_color(piece)
		_marks.set_instance_color(piece, Color(looks.r, _pack(CLEAN), looks.b, looks.a))


## Three colours in one number, because a piece has room for only eight numbers.
func _pack(look: Color) -> float:
	return float((look.r8 << 16) | (look.g8 << 8) | look.b8)


## Two numbers from 0 to 4 in one.
func _pair(first: float, second: float) -> float:
	return roundf(first * 1000.0) * 4096.0 + roundf(second * 1000.0)


# --- Dust ---------------------------------------------------------------------------

func _raise_dust(trail: Trail, place: Vector3, up: Vector3, speed: Vector3, slip: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(place) > DUST_REACH:
		return
	var look := GROUNDS[trail.kind]
	var strength: float = look["amount"] * clampf(smoothstep(2.0, 18.0, speed.length()) + slip, 0.0, 1.3)
	if strength < 0.04:
		return
	trail.puffs_due += trail.last.distance_to(place) / 0.6 + slip * get_process_delta_time() * 14.0
	while trail.puffs_due >= 1.0:
		trail.puffs_due -= 1.0
		var spread := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
		var push := speed * randf_range(0.05, 0.3) + up * randf_range(0.2, 1.6) + spread * 0.9
		var size: float = look["size"] * randf_range(0.6, 1.4) * (0.6 + 0.4 * strength)
		var seconds: float = look["seconds"] * randf_range(0.7, 1.2)
		# The shader places the puff by itself, so the rest of the transform carries numbers.
		_puffs.set_instance_transform(_next_puff, Transform3D(
				Basis(push, Vector3(_clock, seconds, size), Vector3(randf(), 0.0, 1.0)),
				place.lerp(trail.last, randf()) + up * 0.08))
		var colour: Color = look["dust"].srgb_to_linear()
		_puffs.set_instance_color(_next_puff, Color(colour.r, colour.g, colour.b, strength))
		_next_puff = (_next_puff + 1) % PUFFS
