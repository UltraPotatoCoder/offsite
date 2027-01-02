extends RefCounted
## What has grown over a building. Keep these in a node of their own called Plants, so that they
## are easy to change or leave out.

const Shapes := preload("res://modules/places/kit/shapes.gd")
const OAK := Vector2i(0, 0)
const BIRCH := Vector2i(1, 0)
const WILLOW := Vector2i(3, 0)
const FERN := Vector2i(1, 1)
const CLUMP := Vector2i(0, 2)
const STRANDS := Vector2i(1, 2)
const GRASS := Vector2i(2, 2)
const DRY_GRASS := Vector2i(3, 2)
const FLOWERS := Vector2i(0, 3)


## Ivy that hangs over an edge, towards +z. Width is its length along the edge and height how far
## it hangs down. Kinds: 0 in patches, 1 thick everywhere.
static func ivy_edge(k: Shapes) -> void:
	k.usual(4.0, 1.6)
	var steps := maxi(int(k.size.x / (0.34 if k.variant == 1 else 0.5)), 1)
	for i in steps:
		var x := -k.size.x / 2.0 + (i + k.random.randf()) * k.size.x / steps
		# Grows in patches, longest in the middle of each.
		var patch := 0.5 + 0.5 * sin(x * 1.5 + hash(k.at.origin) % 7)
		if k.variant == 0 and patch < k.random.randf_range(0.0, 0.45):
			continue
		_clump(k, Vector3(x, 0.06, 0.06), Vector3(0, 0.75, 0.66), k.random.randf_range(0.4, 0.75))
		var long := k.size.y * k.random.randf_range(0.35, 1.0) * lerpf(0.5, 1.0, patch)
		_leaf(k, STRANDS, Vector3(x, -long / 2.0 + 0.05, k.random.randf_range(0.10, 0.24)), Vector3.RIGHT * minf(long * 0.45, 0.75), Vector3.UP * long / 2.0, Vector3(x, -long / 2.0, -3))


## Ivy that has climbed up a wall from the ground, facing +z. Put it on the outside of a wall.
static func ivy_wall(k: Shapes) -> void:
	k.usual(3.0, 3.0)
	var count := int(k.size.x * k.size.y * 1.9)
	for i in count:
		var x := k.random.randf_range(-0.5, 0.5) * k.size.x
		# Wide at the bottom and ragged at the top.
		var top := k.size.y * (1.0 - pow(absf(x) / (k.size.x * 0.5), 2.0) * 0.75) * (0.75 + 0.25 * sin(x * 4.0 + 1.0))
		var y := pow(k.random.randf(), 1.15) * top
		var size := lerpf(0.55, 0.3, y / k.size.y) * k.random.randf_range(0.8, 1.2)
		_clump(k, Vector3(x, y + 0.1, 0.07 + k.random.randf() * 0.1), Vector3(k.random.randf_range(-0.2, 0.2), 1, k.random.randf_range(-0.1, 0.35)).normalized(), size)
	k.details(true)
	for i in int(k.size.x * 1.2):
		var x := k.random.randf_range(-0.4, 0.4) * k.size.x
		var points := PackedVector3Array()
		for s in 5:
			points.append(Vector3(x + sin(s * 1.7 + x * 3.0) * 0.16, s / 4.0 * k.size.y * 0.7, 0.03))
		k.add_line("wood", points, 0.022, Color("5b4a36"), 4)
	k.details(false)


## Grass, weeds and a few flowers over an area. Kinds: 0 mixed, 1 in rows along cracks 4 m apart, 2 dry.
static func weeds(k: Shapes) -> void:
	k.usual(4.0, 0.5, 4.0)
	var count := int(k.size.x * k.size.z * (0.75 if k.variant != 1 else 0.5)) + 2
	for i in count:
		var place := Vector3(k.random.randf_range(-0.5, 0.5) * k.size.x, 0, k.random.randf_range(-0.5, 0.5) * k.size.z)
		if k.variant == 1:
			if i % 2:
				place.x = (roundf((place.x + k.size.x / 2.0) / 4.0) * 4.0 - k.size.x / 2.0) + k.random.randf_range(-0.12, 0.12)
			else:
				place.z = (roundf((place.z + k.size.z / 2.0) / 4.0) * 4.0 - k.size.z / 2.0) + k.random.randf_range(-0.12, 0.12)
		var kind := k.random.randf()
		var cell := GRASS
		if k.variant == 2:
			cell = DRY_GRASS
		elif kind > 0.88:
			cell = FLOWERS
		elif kind > 0.76:
			cell = FERN
		k.add_tuft(cell, place, k.size.y * k.random.randf_range(0.7, 1.9), k.random.randf_range(0.8, 1.05))


## A round bush.
static func bush(k: Shapes) -> void:
	k.usual(1.8, 1.4)
	var middle := Vector3(0, k.size.y * 0.42, 0)
	var half := Vector3(k.size.x, k.size.y, k.size.x) * 0.5
	for i in (10 if k.simple else 26):
		var way := Vector3(k.random.randfn(), k.random.randfn() * 0.8 + 0.25, k.random.randfn()).normalized()
		_ball_leaf(k, CLUMP if i % 3 else BIRCH, middle, way, half * 0.66, half.x * (1.0 if k.simple else 0.62))


## A young tree that came up through the floor or a crack. Kinds: 0 leafy, 1 light and airy.
static func sapling(k: Shapes) -> void:
	k.usual(2.6, 5.0)
	var high := k.size.y
	var points := PackedVector3Array()
	for i in 5:
		var t := i / 4.0
		points.append(Vector3(sin(t * 3.0) * 0.22, t * high * 0.8, sin(t * 2.0 + 1.0) * 0.18 - 0.15))
	for i in 4:
		k.add_bar("wood", points[i], points[i + 1], lerpf(high * 0.024, 0.03, i / 4.0), Color("6b5a46"), 7, lerpf(high * 0.024, 0.03, (i + 1) / 4.0))
	k.add_solid_post(Vector3.ZERO, 0.14, high * 0.6)
	var cell := BIRCH if k.variant == 1 else OAK
	for c in 5:
		var angle := c * 2.4
		var middle := points[3 if c < 3 else 4] + Vector3(cos(angle) * k.size.x * 0.26, (c - 1) * high * 0.055, sin(angle) * k.size.x * 0.26)
		k.add_bar("wood", points[2].lerp(points[3], c / 5.0), middle, 0.035, Color("6b5a46"), 5, 0.015)
		for i in (4 if k.simple else 11):
			var way := Vector3(k.random.randfn(), k.random.randfn() * 0.7 + 0.2, k.random.randfn()).normalized()
			_ball_leaf(k, cell, middle, way, Vector3.ONE * k.size.x * 0.2, k.size.x * (0.34 if k.simple else 0.24))


## Plants and moss on a flat roof, or anywhere that earth has gathered.
static func roof_green(k: Shapes) -> void:
	k.usual(4.0, 0.5, 3.0)
	for i in maxi(int(k.size.x * k.size.z / 4.0), 1):
		k.add_stain("stone", Vector3(k.random.randf_range(-0.35, 0.35) * k.size.x, 0.012 + i * 0.002, k.random.randf_range(-0.35, 0.35) * k.size.z), Vector2(1.0, 0.8) * k.random.randf_range(0.6, 1.2), Color("56683a"))
	weeds(k)
	if k.simple:
		return
	for i in int(k.size.x * k.size.z * 0.35):
		_clump(k, Vector3(k.random.randf_range(-0.5, 0.5) * k.size.x, 0.12, k.random.randf_range(-0.5, 0.5) * k.size.z), Vector3(k.random.randf_range(-1, 1), 0.8, k.random.randf_range(-1, 1)).normalized(), k.random.randf_range(0.3, 0.6))


## Ivy around a post or a pipe. Width is the thickness of the post.
static func ivy_post(k: Shapes) -> void:
	k.usual(0.6, 3.5)
	var count := int(k.size.y * 6.0)
	for i in count:
		var t := (i + 0.5) / count
		var angle := i * 1.9
		var out := Vector3(cos(angle), 0, sin(angle))
		_clump_to(k, Vector3(0, t * k.size.y, 0) + out * (k.size.x * 0.5 + 0.08), out, Vector3.UP, lerpf(0.5, 0.24, t))


static func _clump(k: Shapes, place: Vector3, up: Vector3, size: float) -> void:
	_leaf(k, CLUMP, place, Vector3.RIGHT.rotated(Vector3.BACK, k.random.randf_range(-0.6, 0.6)) * size, up * size, place - Vector3(0, 0.6, 1.2))


static func _clump_to(k: Shapes, place: Vector3, out: Vector3, up: Vector3, size: float) -> void:
	_leaf(k, CLUMP, place, up.cross(out).normalized() * size, (up + out * 0.25).normalized() * size, place - out)


static func _ball_leaf(k: Shapes, cell: Vector2i, middle: Vector3, way: Vector3, far: Vector3, size: float) -> void:
	var place := middle + way * far
	var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	_leaf(k, cell, place, side * size, (side.cross(way) * 0.8 + way * 0.5).normalized() * size, middle)


static func _leaf(k: Shapes, cell: Vector2i, place: Vector3, right: Vector3, up: Vector3, crown: Vector3) -> void:
	if k.is_skipped():
		return
	var tone := k.random.randf_range(0.72, 1.05)
	k.card(cell, k.at * place, k.at.basis * right, k.at.basis * up, Color(tone, tone, tone), k.at * crown)
