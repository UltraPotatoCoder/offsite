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
## How far a wheel has to be above the terrain to be on a bridge.
const BRIDGE_HEIGHT := 0.3
const ASPHALT := 8
## How far the camera moves before the picture for the grass follows it, in metres.
const PICTURE_STEP := 4.0

## What each kind of ground does, in the order of the terrain's textures.
## "dust" is its colour, "amount" how much there is from 0 to 1, "size" how wide a puff
## gets in metres, and "seconds" how long it hangs there. "mark" is what the ground's colour
## is multiplied with, "depth" how deep the groove looks, and "rolling" how clear the mark
## is when the tyre does not slide.
const GROUNDS: Array[Dictionary] = [
	{ "dust": Color("c2b67c"), "amount": 0.35, "size": 1.0, "seconds": 1.8, "mark": Color(0.42, 0.44, 0.34), "depth": 0.4, "rolling": 1.0 },
	{ "dust": Color("a8855a"), "amount": 0.45, "size": 1.0, "seconds": 1.8, "mark": Color(0.45, 0.42, 0.40), "depth": 0.4, "rolling": 1.0 },
	{ "dust": Color("cfa572"), "amount": 0.85, "size": 1.4, "seconds": 2.8, "mark": Color(0.58, 0.54, 0.50), "depth": 0.7, "rolling": 1.0 },
	{ "dust": Color("c4c2b2"), "amount": 0.35, "size": 1.0, "seconds": 1.8, "mark": Color(0.52, 0.52, 0.52), "depth": 0.0, "rolling": 0.35 },
	{ "dust": Color("eccb90"), "amount": 1.00, "size": 1.7, "seconds": 3.2, "mark": Color(0.76, 0.69, 0.60), "depth": 1.0, "rolling": 1.0 },
	{ "dust": Color("e58a4a"), "amount": 0.85, "size": 1.5, "seconds": 2.8, "mark": Color(0.60, 0.52, 0.48), "depth": 0.3, "rolling": 0.8 },
	{ "dust": Color("7c6248"), "amount": 0.20, "size": 0.7, "seconds": 1.0, "mark": Color(0.48, 0.45, 0.43), "depth": 1.0, "rolling": 1.0 },
	{ "dust": Color(1.10, 1.12, 1.16), "amount": 1.00, "size": 1.5, "seconds": 2.4, "mark": Color(0.46, 0.53, 0.64), "depth": 1.0, "rolling": 1.0 },
	{ "dust": Color("c2bbae"), "amount": 0.30, "size": 1.0, "seconds": 1.8, "mark": Color(0.36, 0.36, 0.37), "depth": 0.0, "rolling": 0.3 },
	{ "dust": Color("d1c2a2"), "amount": 0.70, "size": 1.2, "seconds": 2.4, "mark": Color(0.58, 0.56, 0.54), "depth": 0.4, "rolling": 0.9 },
	{ "dust": Color("e3c070"), "amount": 0.70, "size": 1.3, "seconds": 2.4, "mark": Color(0.50, 0.44, 0.36), "depth": 0.4, "rolling": 1.0 },
	{ "dust": Color("d6d1c0"), "amount": 0.70, "size": 1.3, "seconds": 2.4, "mark": Color(0.52, 0.52, 0.52), "depth": 0.1, "rolling": 0.6 },
]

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


## The mark one wheel is making right now.
class Trail:
	var from: Vector3
	var last: Vector3
	## The direction of the finished piece before the newest one, and which one it is.
	var direction := Vector3.ZERO
	var piece_before := -1
	## The newest piece, which still grows with the wheel. -1 when it has yet to start.
	var piece := -1
	## How far this wheel has rolled, for a tread that carries on from piece to piece.
	var rolled := 0.0
	var kind := 0
	var strength := 0.0
	var puffs_due := 0.0
	## The last frame in which the wheel was on the ground.
	var frame := 0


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
		if not is_instance_valid(wheel) or Engine.get_process_frames() - _trails[wheel].frame > 1:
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


func _on_wheel_rolled(wheel: Node3D, place: Vector3, up: Vector3, speed: Vector3, slip: float) -> void:
	if world.water_height(place) > place.y + 0.03:
		_trails.erase(wheel)
		return
	var trail: Trail = _trails.get(wheel)
	if trail == null or trail.last.distance_to(place) > JUMP:
		trail = Trail.new()
		trail.from = place
		trail.last = place
		trail.kind = _kind_at(place)
		_trails[wheel] = trail
	var moved := trail.last.distance_to(place)
	trail.last = place
	trail.frame = Engine.get_process_frames()
	_draw_mark(trail, place, up, slip)
	_raise_dust(trail, place, up, speed, slip, moved)


func _kind_at(place: Vector3) -> int:
	if place.y > world.ground_height(place) + BRIDGE_HEIGHT:
		return ASPHALT
	var found := world.terrain.data.get_texture_id(place)
	if is_nan(found.x):
		return ASPHALT
	return clampi(int(found.y if found.z > 0.5 else found.x), 0, GROUNDS.size() - 1)


# --- Marks --------------------------------------------------------------------------

func _draw_mark(trail: Trail, place: Vector3, up: Vector3, slip: float) -> void:
	var length := trail.from.distance_to(place)
	if length < 0.02:
		return
	var direction := (place - trail.from) / length
	var strength := maxf(GROUNDS[trail.kind]["rolling"], slip)
	if trail.piece < 0:
		trail.piece = _next_mark
		trail.strength = strength
		_next_mark = (_next_mark + 1) % MARKS
		for look in _looks:
			look.set_shader_parameter("oldest", _next_mark)
	_place_piece(trail, place, direction, up)
	var bend := trail.direction.angle_to(direction) if trail.piece_before >= 0 else 0.0
	if length > LONGEST or length > SHORTEST and (bend > SHARPEST or absf(strength - trail.strength) > 0.15):
		# This piece is finished, so the next one starts here.
		trail.piece_before = trail.piece
		trail.piece = -1
		trail.direction = direction
		trail.from = place
		trail.rolled = fmod(trail.rolled + length, 32.0)
		trail.kind = _kind_at(place)


## Stretches the newest piece up to the wheel. Pieces meet halfway around the bend.
func _place_piece(trail: Trail, to: Vector3, direction: Vector3, up: Vector3) -> void:
	var look := GROUNDS[trail.kind]
	var side := direction.cross(up).normalized()
	_marks.set_instance_transform(trail.piece, Transform3D(
			Basis(side * TYRE_WIDTH, side.cross(direction), direction * trail.from.distance_to(to)), (trail.from + to) / 2.0))
	var corner := 0.0
	if trail.piece_before >= 0:
		corner = tan(clampf(trail.direction.signed_angle_to(direction, up), -1.5, 1.5) / 2.0)
		var before := _marks.get_instance_custom_data(trail.piece_before)
		before.g = corner
		_marks.set_instance_custom_data(trail.piece_before, before)
	_marks.set_instance_custom_data(trail.piece, Color(corner, 0.0, trail.rolled, trail.strength * float(look["depth"])))
	# Both wheels roll over the same line, so each one does half of the work.
	var tint := Color.WHITE.lerp(look["mark"], trail.strength)
	_marks.set_instance_color(trail.piece, Color(sqrt(tint.r), sqrt(tint.g), sqrt(tint.b)))


# --- Dust ---------------------------------------------------------------------------

func _raise_dust(trail: Trail, place: Vector3, up: Vector3, speed: Vector3, slip: float, moved: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(place) > DUST_REACH:
		return
	var look := GROUNDS[trail.kind]
	var strength: float = look["amount"] * clampf(smoothstep(2.0, 18.0, speed.length()) + slip, 0.0, 1.3)
	if strength < 0.04:
		return
	trail.puffs_due += moved / 0.6 + slip * get_process_delta_time() * 14.0
	while trail.puffs_due >= 1.0:
		trail.puffs_due -= 1.0
		var spread := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
		var push := speed * randf_range(0.05, 0.3) + up * randf_range(0.2, 1.6) + spread * 0.9
		var size: float = look["size"] * randf_range(0.6, 1.4) * (0.6 + 0.4 * strength)
		var seconds: float = look["seconds"] * randf_range(0.7, 1.2)
		# The shader places the puff by itself, so the rest of the transform carries numbers.
		_puffs.set_instance_transform(_next_puff, Transform3D(
				Basis(push, Vector3(_clock, seconds, size), Vector3(randf(), 0.0, 1.0)),
				place + up * 0.08 - speed * randf() * get_process_delta_time()))
		var colour: Color = look["dust"].srgb_to_linear()
		_puffs.set_instance_color(_next_puff, Color(colour.r, colour.g, colour.b, strength))
		_next_puff = (_next_puff + 1) % PUFFS
