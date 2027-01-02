class_name AnimalBody
extends Node3D
## The visible animal: builds the model from an AnimalShape and moves its legs, neck and tail.
## It faces along -Z, and its feet are at 0.

const MeshKit := preload("res://modules/art/mesh_kit.gd")
const COAT := "coat"
## Where in a stride each leg is: front left, front right, back left, back right.
const WALKING: Array[float] = [0.0, 0.5, 0.75, 0.25]
const RUNNING: Array[float] = [0.0, 0.12, 0.5, 0.62]
const HOPPING: Array[float] = [0.0, 0.05, 0.5, 0.5]
const FALL_SECONDS := 0.5

## Every model is made once, and shared by all animals with the same shape.
static var _models: Dictionary[AnimalShape, Dictionary] = {}
static var _material: StandardMaterial3D

var shape: AnimalShape
var antlers := false
## Set these every frame: the speed in m/s, and the speeds at which it walks and runs.
var pace := 0.0
var walk_speed := 1.3
var run_speed := 10.0
var head_down := false
var biting := false
var dead := false
## The slope of the ground below it, in radians. Uphill is positive.
var tilt := 0.0

var _stride := randf()
var _clock := randf() * 10.0
var _fallen := 0.0
var _bite := 0.0
var _nod := 0.0
var _trunk := Node3D.new()
var _neck := Node3D.new()
var _head := Node3D.new()
var _tail := Node3D.new()
var _thighs: Array[Node3D] = []
var _shins: Array[Node3D] = []


## Call it once, before the animal is shown. It is not seen from further than [param seen_from].
func build(from_shape: AnimalShape, with_antlers: bool, seen_from: float) -> void:
	shape = from_shape
	antlers = with_antlers
	if not _models.has(shape):
		_models[shape] = _make_model(shape)
	var model := _models[shape]
	add_child(_trunk)
	_show(_trunk, model["trunk"], seen_from)

	_neck.position = Vector3(0.0, shape.leg_length + shape.body_height * 0.68, -shape.body_length * 0.42)
	_trunk.add_child(_neck)
	_show(_neck, model["neck"], seen_from)
	_head.position = Vector3(0.0, 0.0, -shape.neck_length)
	_neck.add_child(_head)
	_show(_head, model["head"], seen_from)
	if antlers:
		_show(_head, model["antlers"], seen_from)
	_tail.position = Vector3(0.0, shape.leg_length + shape.body_height * 0.75, shape.body_length * 0.48)
	_trunk.add_child(_tail)
	_show(_tail, model["tail"], seen_from)

	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var thigh := Node3D.new()
		thigh.position = Vector3(side * shape.body_width * 0.3, shape.leg_length * 1.08,
				shape.body_length * (-0.34 if i < 2 else 0.36))
		_trunk.add_child(thigh)
		_show(thigh, model["thigh"] if i < 2 else model["haunch"], seen_from)
		var shin := Node3D.new()
		shin.position.y = -shape.leg_length * 0.54
		thigh.add_child(shin)
		_show(shin, model["shin"], seen_from)
		_thighs.append(thigh)
		_shins.append(shin)


func _process(delta: float) -> void:
	if shape == null:
		return
	_clock += delta
	_fallen = move_toward(_fallen, 1.0 if dead else 0.0, delta / FALL_SECONDS)
	_bite = move_toward(_bite, 1.0 if biting else 0.0, delta * 8.0)
	_nod = move_toward(_nod, 1.0 if head_down and not dead else 0.0, delta * 1.6)
	var running := clampf(inverse_lerp(walk_speed * 1.5, maxf(run_speed * 0.6, walk_speed * 2.0), pace), 0.0, 1.0)
	var moving := clampf(pace / (walk_speed * 0.6), 0.0, 1.0)
	var step := shape.leg_length * lerpf(2.0, 5.5, running)
	_stride = fposmod(_stride + pace * delta / step, 1.0)

	var fast := HOPPING if shape.hops else RUNNING
	for i in 4:
		var at := TAU * (_stride + lerpf(WALKING[i], fast[i], 1.0 if shape.hops else running))
		var swing := sin(at) * lerpf(0.38, 0.85, running) * moving
		var lift := maxf(cos(at), 0.0) * lerpf(0.6, 1.3, running) * moving
		# Back legs are always a little bent.
		var bent := 0.0 if i < 2 else 0.22
		_thighs[i].rotation.x = swing - bent + lift * 0.25
		_shins[i].rotation.x = bent * 1.6 - lift

	var bounce := shape.leg_length * lerpf(0.02, 0.9 if shape.hops else 0.22, running) * moving
	_trunk.position.y = absf(sin(PI * _stride)) * bounce + shape.body_width * 0.5 * _fallen
	_trunk.rotation.x = tilt + sin(TAU * _stride) * 0.12 * running * moving - 0.15 * _bite
	_trunk.rotation.z = PI / 2.0 * ease(_fallen, 2.0)

	var up := deg_to_rad(shape.neck_angle)
	# Stretches out while running, and reaches the ground while grazing.
	var neck := lerpf(up, up * 0.55, running) + sin(TAU * _stride) * 0.08 * moving
	var reach := minf(_neck.position.y / (shape.neck_length + shape.head_length * 0.6), 0.4 if shape.hops else 0.95)
	neck = lerpf(neck, -asin(reach), _nod) - 0.5 * _bite
	_neck.rotation.x = neck
	_head.rotation.x = lerpf(-neck - 0.15, -0.35 + sin(_clock * 7.0) * 0.06, _nod)
	_tail.rotation.x = -deg_to_rad(lerpf(shape.tail_angle, 5.0, running * 0.7))
	_tail.rotation.y = sin(_clock * 3.0) * 0.18


func _show(parent: Node3D, mesh: Mesh, seen_from: float) -> void:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.visibility_range_end = seen_from
	parent.add_child(shown)


# --- The model ----------------------------------------------------------------------

static func _make_model(of: AnimalShape) -> Dictionary:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.92
	var model := {}
	var long := of.body_length
	var wide := of.body_width
	var high := of.body_height
	var middle := of.leg_length + high * 0.5

	# From the rump to the chest. Each ring is where it is along z and y, its width and its height.
	var kit := MeshKit.new()
	_hull(kit, [
		Vector4(long * 0.52, middle + high * 0.10, wide * 0.35, high * 0.40),
		Vector4(long * 0.42, middle + high * 0.06, wide * 0.88, high * 0.84),
		Vector4(long * 0.16, middle + high * 0.03, wide * 0.94, high * 0.86),
		Vector4(-long * 0.14, middle, wide, high * 0.96),
		Vector4(-long * 0.38, middle + high * 0.02, wide * 0.90, high),
		Vector4(-long * 0.52, middle + high * 0.08, wide * 0.50, high * 0.56),
	], of.coat, of.belly)
	model["trunk"] = _finish(kit)

	kit = MeshKit.new()
	var thick := of.neck_thickness
	_hull(kit, [
		Vector4(thick * 0.5, -thick * 0.25, thick * 1.25, thick * 1.7),
		Vector4(-of.neck_length * 0.5, 0.0, thick * 0.95, thick * 1.15),
		Vector4(-of.neck_length * 1.06, 0.0, thick * 0.8, thick * 0.85),
	], of.coat, of.belly)
	model["neck"] = _finish(kit)
	model["head"] = _make_head(of)
	model["antlers"] = _make_antlers(of)

	kit = MeshKit.new()
	_hull(kit, [
		Vector4(-0.01, 0.0, of.tail_thickness, of.tail_thickness),
		Vector4(of.tail_length * 0.55, 0.0, of.tail_thickness * 1.5, of.tail_thickness * 1.5),
		Vector4(of.tail_length, 0.0, of.tail_thickness * 0.35, of.tail_thickness * 0.35),
	], of.coat, of.tail)
	model["tail"] = _finish(kit)

	var upper := of.leg_length * 0.56
	var lower := of.leg_length * 0.54
	var leg := of.leg_thickness
	model["thigh"] = _limb(upper, leg * 2.1, leg * 1.15, of.coat)
	model["haunch"] = _limb(upper, leg * 3.0, leg * 1.25, of.coat)
	kit = MeshKit.new()
	_rod(kit, [Vector3(0.0, leg * 0.3, 0.0), Vector3(0.0, -lower * 0.9, 0.0)], [leg * 0.6, leg * 0.45], of.legs)
	kit.box(COAT, Transform3D(Basis(), Vector3(0.0, -lower * 0.94, -leg * 0.25)),
			Vector3(leg * 1.1, lower * 0.12, leg * 1.7), of.nose, leg * 0.2)
	model["shin"] = _finish(kit)
	return model


static func _make_head(of: AnimalShape) -> Mesh:
	var kit := MeshKit.new()
	var long := of.head_length
	var wide := of.head_width
	_hull(kit, [
		Vector4(long * 0.30, 0.0, wide * 0.6, wide * 0.7),
		Vector4(long * 0.08, wide * 0.08, wide, wide * 1.1),
		Vector4(-long * 0.22, 0.0, wide * 0.82, wide * 0.9),
		Vector4(-long * 0.48, -wide * 0.14, wide * 0.48, wide * 0.54),
		Vector4(-long * 0.70, -wide * 0.18, wide * 0.36, wide * 0.40),
	], of.coat, of.belly)
	kit.box(COAT, Transform3D(Basis(), Vector3(0.0, -wide * 0.06, -long * 0.70)),
			Vector3(wide * 0.26, wide * 0.18, wide * 0.16), of.nose, wide * 0.04)
	for side: float in [-1.0, 1.0]:
		kit.box(COAT, Transform3D(Basis(), Vector3(side * wide * 0.43, wide * 0.18, -long * 0.18)),
				Vector3(wide * 0.10, wide * 0.17, wide * 0.19), of.nose, wide * 0.03)
		var root := Vector3(side * wide * 0.32, wide * 0.45, long * 0.10)
		var way := Vector3(side * 0.38, 1.0, 0.25).normalized()
		var half := clampf(of.ear_length * 0.26, 0.012, wide * 0.3)
		_rod(kit, [root, root + way * of.ear_length * 0.5, root + way * of.ear_length],
				[half * 0.7, half, half * 0.12], of.coat.darkened(0.1))
	return _finish(kit)


static func _make_antlers(of: AnimalShape) -> Mesh:
	var kit := MeshKit.new()
	var bone := Color("cbb892")
	var size := of.head_length
	for side: float in [-1.0, 1.0]:
		var root := Vector3(side * of.head_width * 0.2, of.head_width * 0.5, 0.0)
		var bend := root + Vector3(side * 0.55, 0.75, 0.45) * size
		var tip := bend + Vector3(side * 0.15, 0.85, -0.45) * size
		_rod(kit, [root, bend, tip], [0.03, 0.024, 0.008], bone)
		for part: float in [0.35, 0.95]:
			var from := root.lerp(bend, part)
			_rod(kit, [from, from + Vector3(side * 0.1, 0.5, -0.5) * size], [0.02, 0.007], bone)
	return _finish(kit)


static func _limb(long: float, top: float, bottom: float, colour: Color) -> Mesh:
	var kit := MeshKit.new()
	_rod(kit, [Vector3(0.0, top * 0.6, 0.0), Vector3(0.0, -long * 0.3, 0.0), Vector3(0.0, -long, 0.0)],
			[top * 0.55, top * 0.6, bottom * 0.6], colour)
	return _finish(kit)


static func _finish(kit: MeshKit) -> Mesh:
	return kit.build({ COAT: _material })


## A skin with flat faces over a row of eight-sided rings. Each ring is its z, its y, its width
## and its height. Faces that look down get the second colour.
static func _hull(kit: MeshKit, rings: Array[Vector4], top: Color, under: Color) -> void:
	var outlines: Array[PackedVector3Array] = []
	for ring in rings:
		var outline := PackedVector3Array()
		for k in 8:
			var angle := TAU * (k + 0.5) / 8.0
			outline.append(Vector3(cos(angle) * ring.z * 0.5, ring.y + sin(angle) * ring.w * 0.5, ring.x))
		outlines.append(outline)
	for i in outlines.size() - 1:
		for k in 8:
			var n := (k + 1) % 8
			# Side 5 is the lowest one, and 4 and 6 are next to it.
			var colour := under if k == 5 else top.lerp(under, 0.45) if k == 4 or k == 6 else top
			if k == 1:
				colour = top.darkened(0.12)
			_face(kit, [outlines[i][k], outlines[i][n], outlines[i + 1][n], outlines[i + 1][k]],
					Vector3(0.0, (rings[i].y + rings[i + 1].y) / 2.0, (rings[i].x + rings[i + 1].x) / 2.0), colour)
	var inside := Vector3(0.0, rings[1].y, rings[1].x)
	for k in range(1, 7):
		_face(kit, [outlines[0][0], outlines[0][k], outlines[0][k + 1]], inside, top)
		_face(kit, [outlines[-1][0], outlines[-1][k], outlines[-1][k + 1]], inside, top)


## A bar with six flat sides along a line of points.
static func _rod(kit: MeshKit, points: Array[Vector3], radii: Array[float], colour: Color) -> void:
	var along := (points[-1] - points[0]).normalized()
	var side := along.cross(Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.UP).normalized()
	var rings: Array[PackedVector3Array] = []
	for i in points.size():
		var ring := PackedVector3Array()
		for k in 6:
			ring.append(points[i] + side.rotated(along, TAU * k / 6.0) * radii[i])
		rings.append(ring)
	for i in points.size() - 1:
		for k in 6:
			var n := (k + 1) % 6
			_face(kit, [rings[i][k], rings[i][n], rings[i + 1][n], rings[i + 1][k]], (points[i] + points[i + 1]) / 2.0, colour)
	for k in range(1, 5):
		_face(kit, [rings[0][0], rings[0][k], rings[0][k + 1]], points[1], colour)
		_face(kit, [rings[-1][0], rings[-1][k], rings[-1][k + 1]], points[-2], colour)


## A flat face with three or four corners, turned so that it is seen from outside.
static func _face(kit: MeshKit, corners: Array[Vector3], inside: Vector3, colour: Color) -> void:
	var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0])
	if normal.dot(corners[0] - inside) < 0.0:
		corners.reverse()
	for i in range(1, corners.size() - 1):
		kit.triangle(COAT, corners[0], corners[i], corners[i + 1], colour)
