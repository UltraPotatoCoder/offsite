class_name Survivor
extends Node3D
## The player's body: poses the limbs of survivor.glb on foot and on a bike, and lets
## them fall as a ragdoll. It only changes looks, so every PC works it out for itself.
##
## On foot this node is at the feet. On a bike it is at the seat.

const SMOOTHING := 14.0
## The most the rider leans to each side on a bike, riding slowly and riding fast. It
## grows smoothly between the two speeds. The bike leans further, under the rider.
const SLOW_LEAN := deg_to_rad(5.0)
const FAST_LEAN := deg_to_rad(10.0)
const SLOW_KMH := 30.0
const FAST_KMH := 60.0
## The rider reaches that limit when the bike leans this far.
const FULL_BIKE_LEAN := deg_to_rad(25.0)
const EYES := Vector3(0.0, 0.195, -0.10)
## Limbs that become a physics body in a fall: where the bone ends, how thick it is,
## how heavy it is, and how far it swings. A hinge has its lowest and highest angle.
const FALLING := {
	"Hips": { "end": Vector3(0.0, 0.10, 0.0), "radius": 0.13, "mass": 14.0 },
	"Chest": { "end": Vector3(0.0, 0.34, 0.0), "radius": 0.15, "mass": 22.0, "swing": 0.45 },
	"Head": { "end": Vector3(0.0, 0.24, 0.0), "radius": 0.11, "mass": 6.0, "swing": 0.6 },
	"UpperArmLeft": { "end": Vector3(-0.023, -0.27, 0.0), "radius": 0.05, "mass": 2.5, "swing": 1.4 },
	"UpperArmRight": { "end": Vector3(0.023, -0.27, 0.0), "radius": 0.05, "mass": 2.5, "swing": 1.4 },
	"LowerArmLeft": { "end": Vector3(0.0, -0.34, -0.01), "radius": 0.045, "mass": 2.0, "hinge": Vector2(0.0, 2.3) },
	"LowerArmRight": { "end": Vector3(0.0, -0.34, -0.01), "radius": 0.045, "mass": 2.0, "hinge": Vector2(0.0, 2.3) },
	"ThighLeft": { "end": Vector3(-0.013, -0.42, 0.0), "radius": 0.075, "mass": 8.0, "swing": 1.0 },
	"ThighRight": { "end": Vector3(0.013, -0.42, 0.0), "radius": 0.075, "mass": 8.0, "swing": 1.0 },
	"ShinLeft": { "end": Vector3(0.0, -0.46, 0.0), "radius": 0.06, "mass": 5.0, "hinge": Vector2(-2.3, 0.0) },
	"ShinRight": { "end": Vector3(0.0, -0.46, 0.0), "radius": 0.06, "mass": 5.0, "hinge": Vector2(-2.3, 0.0) },
}

var _limbs: Dictionary[String, Node3D] = {}
var _rest: Dictionary[String, Transform3D] = {}
var _bodies: Dictionary[String, RigidBody3D] = {}
## How far the rider leans on the bike. Positive is to the right.
var _lean := 0.0
var _step := 0.0
var _facing := 0.0


func _ready() -> void:
	for limb: Node3D in $Model.find_children("*", "MeshInstance3D"):
		_limbs[limb.name] = limb
		_rest[limb.name] = limb.transform
	wear_helmet(false)


## Colours the scarf and helmet, so players can tell each other apart.
func set_accent(material: Material) -> void:
	for limb: MeshInstance3D in _limbs.values():
		for surface in limb.mesh.get_surface_count():
			if limb.mesh.surface_get_material(surface).resource_name == "Accent":
				limb.set_surface_override_material(surface, material)


func wear_helmet(worn: bool) -> void:
	_limbs["Helmet"].visible = worn
	_limbs["Hair"].visible = not worn


## In first person your own head would block the view. It still casts a shadow.
func hide_head(hidden: bool) -> void:
	for limb in ["Head", "Hair", "Helmet"]:
		(_limbs[limb] as MeshInstance3D).cast_shadow = (
				GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if hidden
				else GeometryInstance3D.SHADOW_CASTING_SETTING_ON)


func eye_position() -> Vector3:
	return _limbs["Head"].to_global(EYES)


## How far the rider leans to the side on a bike, which the view in first person follows.
func lean() -> float:
	return _lean


func hips_transform() -> Transform3D:
	return _limbs["Hips"].global_transform


## Standing, walking, running and jumping. [param moving] is the speed as the player
## sees it: -Z is straight ahead.
func walk(moving: Vector3, on_floor: bool, delta: float) -> void:
	var speed := Vector2(moving.x, moving.z).length()
	var effort := clampf(speed / 6.0, 0.0, 1.0)
	_step_along(moving, 2.0 + speed * 1.45, delta)
	var pose: Dictionary[String, Vector3] = {}
	var hips := Vector3.ZERO
	if on_floor:
		var swing := (0.25 + 0.5 * effort) * minf(speed / 1.5, 1.0)
		for side: Array in [["Left", 0.0], ["Right", PI]]:
			var phase: float = _step + side[1]
			var out := -1.0 if side[0] == "Left" else 1.0
			var knee := swing * 1.5 * maxf(cos(phase), 0.0) + 0.06
			pose["Thigh" + side[0]] = Vector3(sin(phase) * swing + 0.05, 0.0, 0.0)
			pose["Shin" + side[0]] = Vector3(-knee - 0.05, 0.0, 0.0)
			pose["Foot" + side[0]] = Vector3(knee * 0.35, 0.0, 0.0)
			pose["UpperArm" + side[0]] = Vector3(-sin(phase) * swing * 0.8, 0.0, out * 0.10)
			pose["LowerArm" + side[0]] = Vector3(0.15 + effort * 1.1, 0.0, 0.0)
		hips.y = -0.02 - swing * 0.09 * absf(sin(_step))
		var breath := 0.02 * sin(_step) * (1.0 - minf(speed / 1.5, 1.0))
		pose["Chest"] = Vector3(-0.03 - effort * 0.13 + breath, sin(_step) * swing * 0.25, 0.0)
		pose["Head"] = Vector3(effort * 0.10, -sin(_step) * swing * 0.2, 0.0)
	else:
		pose = {
			"ThighLeft": Vector3(0.7, 0.0, 0.0), "ShinLeft": Vector3(-0.9, 0.0, 0.0),
			"ThighRight": Vector3(0.15, 0.0, 0.0), "ShinRight": Vector3(-0.5, 0.0, 0.0),
			"UpperArmLeft": Vector3(0.3, 0.0, -0.7), "UpperArmRight": Vector3(-0.2, 0.0, 0.7),
			"LowerArmLeft": Vector3(0.6, 0.0, 0.0), "LowerArmRight": Vector3(0.6, 0.0, 0.0),
			"Chest": Vector3(-0.12, 0.0, 0.0),
		}
	_pose(pose, hips, 1.0 - exp(-SMOOTHING * delta))


## Down low, with bent knees and flat feet.
func crouch(moving: Vector3, delta: float) -> void:
	const DROP := 0.36
	const STRIDE := 0.26
	var speed := Vector2(moving.x, moving.z).length()
	_step_along(moving, 2.0 + speed * 2.6, delta)
	var stride := STRIDE * minf(speed / 1.2, 1.0)
	var pose: Dictionary[String, Vector3] = {
		"Chest": Vector3(-0.5, sin(_step) * stride * 0.4, 0.0),
		"Head": Vector3(0.42, 0.0, 0.0),
	}
	for side: Array in [["Left", 0.0], ["Right", PI]]:
		var phase: float = _step + side[1]
		var out := -1.0 if side[0] == "Left" else 1.0
		# One foot a little in front when standing still.
		var ahead := 0.06 - out * 0.1 * (1.0 - stride / STRIDE) + sin(phase) * stride
		var leg := _bend_leg(DROP + maxf(cos(phase), 0.0) * stride * 0.5, ahead)
		pose["Thigh" + side[0]] = Vector3(leg.x, 0.0, out * 0.12)
		pose["Shin" + side[0]] = Vector3(leg.y, 0.0, 0.0)
		pose["Foot" + side[0]] = Vector3(-leg.x - leg.y, 0.0, 0.0)
		pose["UpperArm" + side[0]] = Vector3(0.55 - sin(phase) * stride, 0.0, out * 0.15)
		pose["LowerArm" + side[0]] = Vector3(1.0, 0.0, 0.0)
	_pose(pose, Vector3(0.0, -DROP, 0.0), 1.0 - exp(-SMOOTHING * delta))


## On the surface of the water, which is 1.35 m above this node: front crawl when moving,
## and treading water when still.
func swim(moving: Vector3, delta: float) -> void:
	var speed := Vector2(moving.x, moving.z).length()
	var crawls := speed > 0.6
	_step_along(moving, 2.5 + speed * 1.2, delta)
	var pose: Dictionary[String, Vector3] = {
		"Hips": Vector3(-1.25 if crawls else -0.2, 0.0, 0.0),
		"Chest": Vector3(0.1, sin(_step) * 0.2 if crawls else 0.0, 0.0),
		"Head": Vector3(0.85 if crawls else 0.1, 0.0, 0.0),
	}
	for side: Array in [["Left", 0.0], ["Right", PI]]:
		var phase: float = _step + side[1]
		var out := -1.0 if side[0] == "Left" else 1.0
		if crawls:
			# The arms go around: from far ahead down through the water, and back over it.
			pose["UpperArm" + side[0]] = Vector3(-phase, 0.0, out * 0.15)
			pose["LowerArm" + side[0]] = Vector3(0.2 + maxf(sin(phase), 0.0), 0.0, 0.0)
			pose["Thigh" + side[0]] = Vector3(sin(_step * 2.0 + side[1]) * 0.3, 0.0, 0.0)
			pose["Shin" + side[0]] = Vector3(-0.25, 0.0, 0.0)
			pose["Foot" + side[0]] = Vector3(-0.7, 0.0, 0.0)
		else:
			pose["UpperArm" + side[0]] = Vector3(0.5, 0.0, out * (0.8 + 0.25 * sin(_step)))
			pose["LowerArm" + side[0]] = Vector3(0.6, 0.0, 0.0)
			pose["Thigh" + side[0]] = Vector3(0.55 + sin(phase) * 0.35, 0.0, out * 0.15)
			pose["Shin" + side[0]] = Vector3(-0.8 + cos(phase) * 0.35, 0.0, 0.0)
	_pose(pose, Vector3(0.0, 0.28, 0.45) if crawls else Vector3(0.0, -0.05, 0.0), 1.0 - exp(-8.0 * delta))


## Up a wall: the hands reach for the edge first, and then push the body over it.
## [param seconds] is how long ago the climb started.
func climb(seconds: float, delta: float) -> void:
	_facing = lerp_angle(_facing, 0.0, 1.0 - exp(-12.0 * delta))
	$Model.rotation.y = _facing
	var reaching := seconds < 0.25
	var pose: Dictionary[String, Vector3] = {
		"Chest": Vector3(-0.1 if reaching else -0.55, 0.0, 0.0),
		"Head": Vector3(0.3, 0.0, 0.0),
		"ThighLeft": Vector3(0.9 if reaching else 1.5, 0.0, 0.0),
		"ShinLeft": Vector3(-1.3 if reaching else -1.7, 0.0, 0.0),
		"ThighRight": Vector3(0.1 if reaching else 0.6, 0.0, 0.0),
		"ShinRight": Vector3(-0.4 if reaching else -1.1, 0.0, 0.0),
	}
	for side: String in ["Left", "Right"]:
		pose["UpperArm" + side] = Vector3(2.3 if reaching else 0.7, 0.0, 0.0)
		pose["LowerArm" + side] = Vector3(0.3, 0.0, 0.0)
	_pose(pose, Vector3.ZERO, 1.0 - exp(-SMOOTHING * delta))


## Riding a bike. [param holds] is what the hands and feet are on: left hand, right hand,
## left foot, right foot. [param standing] goes from 0 on the seat to 1 up on the pegs,
## and the bike leans under the rider, who stays more upright. [param speed] is in m/s.
func ride(holds: Array[Node3D], standing: float, speed: float) -> void:
	_facing = 0.0
	$Model.rotation.y = 0.0
	var bike_lean := asin(clampf(-global_basis.x.y, -1.0, 1.0))
	var most := lerpf(SLOW_LEAN, FAST_LEAN, smoothstep(SLOW_KMH, FAST_KMH, speed * 3.6))
	_lean = most * clampf(bike_lean / FULL_BIKE_LEAN, -1.0, 1.0)
	# How far the body swings back from the bike's lean, around the seat or the pegs.
	var back := bike_lean - _lean
	var on_seat := Vector3(0.0, 0.085 + absf(back) * 0.08, 0.0).rotated(Vector3.BACK, back)
	var pegs := to_local((holds[2].global_position + holds[3].global_position) / 2.0)
	var on_pegs := pegs + Vector3(0.0, 0.88 - absf(back) * 0.35, 0.06 - absf(back) * 0.1).rotated(Vector3.BACK, back * 0.7)
	var hips := Basis(Vector3.BACK, back) * Basis(Vector3.RIGHT, lerpf(-0.22, -0.42, standing))
	_pose({
		"Hips": hips.get_euler(),
		"Chest": Vector3(lerpf(-0.22, -0.38 - absf(back) * 0.4, standing), 0.0, 0.0),
		"Head": Vector3(lerpf(0.38, 0.62 + absf(back) * 0.4, standing), 0.0, 0.0),
	}, on_seat.lerp(on_pegs, standing) - _rest["Hips"].origin, 1.0)
	for i in 2:
		var side: String = ["Left", "Right"][i]
		var out := global_basis.x * (-1.0 if i == 0 else 1.0)
		var wrist := holds[i].global_position + global_basis * Vector3(0.0, 0.035, 0.075)
		# The elbows hang from the body, so they do not tip with the bike.
		var elbow := (out * 0.9 - global_basis.y * 0.8 + global_basis.z * 0.3).normalized()
		elbow = elbow.rotated(global_basis.z.normalized(), back)
		_reach("UpperArm" + side, "LowerArm" + side, "Hand" + side, wrist, elbow, -1.0)
		_limbs["Hand" + side].global_basis = global_basis * Basis.from_euler(Vector3(1.25, 0.0, 0.0))
		var ankle := holds[i + 2].global_position + global_basis * Vector3(0.0, 0.115, 0.06)
		_reach("Thigh" + side, "Shin" + side, "Foot" + side, ankle, (-global_basis.z + out * 0.25).normalized(), 1.0)
		_limbs["Foot" + side].global_basis = global_basis * Basis(Vector3.UP, -0.12 * (-1.0 if i == 0 else 1.0))


# --- Falling ------------------------------------------------------------------------

func fall(speed: Vector3) -> void:
	if not _bodies.is_empty():
		return
	var poses: Dictionary[String, Transform3D] = {}
	for limb: String in FALLING:
		poses[limb] = _limbs[limb].global_transform.orthonormalized()
	# Join the bodies while standing straight, because the joints measure their limits
	# from there. Then move them to where the limbs are now.
	for limb: String in FALLING:
		_bodies[limb] = _make_body(limb)
	for limb: String in FALLING:
		_join(limb)
	for limb: String in FALLING:
		var body := _bodies[limb]
		body.global_transform = poses[limb]
		body.linear_velocity = speed
	# Tumble forward, in the direction of the fall.
	var spin := Vector3.UP.cross(speed).limit_length(6.0)
	_bodies["Chest"].angular_velocity = spin
	_bodies["Hips"].angular_velocity = spin * 0.6


func is_falling() -> bool:
	return not _bodies.is_empty()


func is_lying_still() -> bool:
	return is_falling() and _bodies["Hips"].linear_velocity.length() < 0.5


## Stops the ragdoll. Move the player to its new place first and pass the
## hips_transform from before that, so the body gets up from where it lay.
func get_up(hips: Transform3D) -> void:
	for body: RigidBody3D in _bodies.values():
		body.queue_free()
	_bodies.clear()
	_facing = 0.0
	$Model.rotation.y = 0.0
	_limbs["Hips"].global_transform = hips


func _process(_delta: float) -> void:
	for limb in _bodies:
		_limbs[limb].global_transform = _bodies[limb].global_transform


func _make_body(limb: String) -> RigidBody3D:
	var shape := CapsuleShape3D.new()
	var end: Vector3 = FALLING[limb]["end"]
	shape.radius = FALLING[limb]["radius"]
	shape.height = maxf(end.length(), shape.radius * 2.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = end / 2.0
	var body := RigidBody3D.new()
	body.add_child(collision)
	body.top_level = true
	body.mass = FALLING[limb]["mass"]
	body.collision_layer = 0
	body.collision_mask = 1
	body.continuous_cd = true
	body.linear_damp = 0.1
	body.angular_damp = 2.5
	add_child(body)
	body.global_transform = _standing(limb)
	return body


func _join(limb: String) -> void:
	var parent := _limbs[limb].get_parent().name
	if parent not in _bodies:
		return
	var joint: Joint3D
	if "hinge" in FALLING[limb]:
		var hinge := HingeJoint3D.new()
		hinge.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
		# A hinge turns around its own Z, which has to point sideways here.
		hinge.basis = Basis(Vector3.UP, PI / 2.0)
		var limits: Vector2 = FALLING[limb]["hinge"]
		hinge.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, limits.x)
		hinge.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, limits.y)
		joint = hinge
	else:
		var cone := ConeTwistJoint3D.new()
		# A cone joint twists around its own X, which has to point along the limb.
		cone.basis = Basis(Vector3.BACK, PI / 2.0)
		cone.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, FALLING[limb]["swing"])
		cone.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, 0.4)
		joint = cone
	joint.position = _bodies[limb].to_local(_standing(limb).origin)
	_bodies[limb].add_child(joint)
	joint.node_a = joint.get_path_to(_bodies[parent])
	joint.node_b = joint.get_path_to(_bodies[limb])


## Where a limb is when standing straight.
func _standing(limb: String) -> Transform3D:
	var place := _rest[limb]
	var parent := _limbs[limb].get_parent()
	while parent.name in _rest:
		place = _rest[parent.name] * place
		parent = parent.get_parent()
	return global_transform.orthonormalized() * place


# --- Posing -------------------------------------------------------------------------

## Turns the body the way it moves, and moves the steps on by [param rate] per second.
func _step_along(moving: Vector3, rate: float, delta: float) -> void:
	var speed := Vector2(moving.x, moving.z).length()
	var backwards := moving.z > 0.3 * speed and speed > 0.4
	if speed > 0.4:
		var ahead := -moving if backwards else moving
		_facing = lerp_angle(_facing, atan2(-ahead.x, -ahead.z), 1.0 - exp(-10.0 * delta))
	else:
		_facing = lerp_angle(_facing, 0.0, 1.0 - exp(-6.0 * delta))
	$Model.rotation.y = _facing
	_step = fmod(_step + rate * delta * (-1.0 if backwards else 1.0), TAU)


## The angles of thigh and shin that put the ankle [param drop] closer to the hips than a
## straight leg, and [param ahead] of them.
func _bend_leg(drop: float, ahead: float) -> Vector2:
	const THIGH := 0.42
	const SHIN := 0.40
	var down := THIGH + SHIN - drop
	var length := minf(Vector2(down, ahead).length(), THIGH + SHIN - 0.001)
	var knee := acos(clampf((THIGH * THIGH + SHIN * SHIN - length * length) / (2.0 * THIGH * SHIN), -1.0, 1.0))
	var hip := acos(clampf((THIGH * THIGH + length * length - SHIN * SHIN) / (2.0 * THIGH * length), -1.0, 1.0))
	return Vector2(atan2(ahead, down) + hip, knee - PI)


func _pose(angles: Dictionary[String, Vector3], hips: Vector3, amount: float) -> void:
	for limb in _limbs:
		var node := _limbs[limb]
		var rest := _rest[limb]
		var target := rest.basis * Basis.from_euler(angles.get(limb, Vector3.ZERO))
		var place := rest.origin + (hips if limb == "Hips" else Vector3.ZERO)
		node.transform = Transform3D(
				node.basis.orthonormalized().slerp(target.orthonormalized(), amount),
				node.position.lerp(place, amount))


## Bends an arm or leg so that its end lands on [param target]. [param bend] is where the
## elbow or knee points, and [param front] is 1 when that is the front of the limb.
func _reach(upper: String, lower: String, end: String, target: Vector3, bend: Vector3, front: float) -> void:
	var from := _limbs[upper].global_position
	var a := _rest[lower].origin.length()
	var b := _rest[end].origin.length()
	var way := target - from
	var distance := clampf(way.length(), 0.05, (a + b) * 0.999)
	way = way.normalized()
	bend = (bend - way * bend.dot(way)).normalized()
	var along := (a * a + distance * distance - b * b) / (2.0 * distance)
	var middle := from + way * along + bend * sqrt(maxf(a * a - along * along, 0.0))
	_point(_limbs[upper], _rest[lower].origin, middle - from, bend * front)
	_point(_limbs[lower], _rest[end].origin, target - middle, bend * front)


func _point(limb: Node3D, bone: Vector3, way: Vector3, front: Vector3) -> void:
	limb.global_basis = _frame(way, front) * _frame(bone, Vector3.FORWARD).inverse()


func _frame(down: Vector3, front: Vector3) -> Basis:
	var y := -down.normalized()
	var x := y.cross(-front).normalized()
	return Basis(x, y, x.cross(y))
