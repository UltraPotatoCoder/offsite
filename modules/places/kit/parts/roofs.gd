extends RefCounted
## Floors, roofs, canopies and the ways up. A roof stands on the top of the walls: put it at their height.

const Shapes := preload("res://modules/places/kit/shapes.gd")


## The floor of a building and what it stands on, which goes 1.5 m down for slopes. Its top is at 0.
static func foundation(k: Shapes) -> void:
	k.usual(8.0, 1.5, 6.0)
	k.add_solid_box("concrete", Vector3(0, -k.size.y / 2.0, 0), Vector3(k.size.x + 0.3, k.size.y, k.size.z + 0.3), Shapes.CONCRETE, 0.05)
	# Painted boards or tiles, with two that came loose.
	k.details(true)
	var step := 1.0
	var tile := k.main(k.palette.floor)
	for x in int(k.size.x / step):
		for z in int(k.size.z / step):
			if k.random.randf() < 0.07:
				continue
			var shade := tile.darkened(0.16) if (x + z) % 2 and k.variant == 1 else tile.darkened(k.random.randf() * 0.07)
			k.add_box("concrete", Vector3(-k.size.x / 2.0 + (x + 0.5) * step, 0.008, -k.size.z / 2.0 + (z + 0.5) * step), Vector3(step - 0.03, 0.02, step - 0.03), shade, 0.0)
	k.details(false)


## A paved yard, level with the ground, with cracks and a broken edge. Its top is at 0.06.
static func yard(k: Shapes) -> void:
	k.usual(12.0, 1.0, 10.0)
	var slab := 4.0
	var across := maxi(roundi(k.size.x / slab), 1)
	var along := maxi(roundi(k.size.z / slab), 1)
	var big := Vector2(k.size.x / across, k.size.z / along)
	for x in across:
		for z in along:
			var middle := Vector3(-k.size.x / 2.0 + (x + 0.5) * big.x, 0.06 - k.size.y / 2.0 - k.random.randf() * 0.03, -k.size.z / 2.0 + (z + 0.5) * big.y)
			k.add_box("concrete", middle, Vector3(big.x - 0.07, k.size.y, big.y - 0.07), k.main(Color("7f7d75")).darkened(k.random.randf() * 0.1), 0.05,
					Vector3(k.random.randf_range(-0.006, 0.006), 0, k.random.randf_range(-0.006, 0.006)))
	k.add_solid(Vector3(0, 0.05 - k.size.y / 2.0, 0), k.size)


## Kinds: 0 a low wall all around, 1 open at the front, 2 open at the back, 3 open on the left (-x), 4 open on the right,
## 5 only the slab, to leave holes between pieces. Use parapet for its edges.
static func roof_flat(k: Shapes) -> void:
	k.usual(8.0, 0.5, 6.0)
	var out := 0.2
	var wide := k.size.x + out * 2.0
	var deep := k.size.z + out * 2.0
	if k.variant == 5:
		k.add_solid_box("concrete", Vector3(0, 0.12, 0), Vector3(k.size.x, 0.24, k.size.z), k.main(k.palette.roof), 0.0)
		return
	k.add_solid_box("concrete", Vector3(0, 0.12, 0), Vector3(wide - 0.02, 0.24, deep - 0.02), k.main(k.palette.roof), 0.0)
	var high := k.size.y
	var edge := k.palette.accent
	for side: Array in [[1, Vector3(0, 0, deep / 2.0), 0.0, wide], [2, Vector3(0, 0, -deep / 2.0), 0.0, wide], [3, Vector3(-wide / 2.0, 0, 0), PI / 2.0, deep], [4, Vector3(wide / 2.0, 0, 0), PI / 2.0, deep]]:
		var turn := Vector3(0, side[2], 0)
		var tall := 0.24 if side[0] == k.variant else high + 0.24
		k.add_solid_box("concrete", side[1] + Vector3.UP * tall / 2.0, Vector3(side[3] + 0.26, tall, 0.26), edge, 0.05, turn)
		if side[0] != k.variant:
			k.add_box("concrete", side[1] + Vector3.UP * (tall + 0.05), Vector3(side[3] + 0.4, 0.13, 0.4), k.palette.trim, 0.04, turn)
	k.details(true)
	for i in int(k.size.x * k.size.z / 14.0):
		k.add_stain("concrete", Vector3(k.random.randf_range(-0.42, 0.42) * k.size.x, 0.25, k.random.randf_range(-0.42, 0.42) * k.size.z), Vector2(k.random.randf_range(0.4, 1.3), k.random.randf_range(0.4, 1.0)), k.main(k.palette.roof).darkened(k.random.randf_range(0.1, 0.25)))
	k.details(false)


## A rounded roof of corrugated iron. Its ends are closed with wall. The ridge runs along z.
static func roof_round(k: Shapes) -> void:
	k.usual(10.0, 2.6, 12.0)
	var steps := 7 if k.simple else 14
	var points := PackedVector2Array()
	for i in steps + 1:
		var t := -1.0 + 2.0 * i / steps
		points.append(Vector2(t * (k.size.x / 2.0 + 0.3), k.size.y * (1.0 - t * t * 0.9) - k.size.y * 0.1))
	var colour := k.main(k.palette.roof)
	var long := k.size.z + 1.0
	for i in steps:
		var a := points[i]
		var b := points[i + 1]
		var middle := (a + b) / 2.0
		var shade := colour.darkened(0.06 * (i % 2))
		k.add_box("metal", Vector3(middle.x, middle.y + 0.06, 0), Vector3(a.distance_to(b) + 0.04, 0.1, long), shade, 0.0, Vector3(0, 0, (b - a).angle()))
		if i % (2 if k.simple else 4) == 0:
			# Few solid shapes for a long curve.
			var c := points[mini(i + (2 if k.simple else 4), steps)]
			k.add_solid(Vector3((a.x + c.x) / 2.0, (a.y + c.y) / 2.0 + 0.1, 0), Vector3(a.distance_to(c) + 0.05, 0.2, long), Vector3(0, 0, (c - a).angle()))
	k.details(true)
	for r in int(long / 0.8):
		var z := -long / 2.0 + (r + 0.5) * 0.8
		for i in steps:
			var a := points[i] + Vector2(0, 0.13)
			var b := points[i + 1] + Vector2(0, 0.13)
			k.add_box("metal", Vector3((a.x + b.x) / 2.0, (a.y + b.y) / 2.0, z), Vector3(a.distance_to(b) + 0.02, 0.05, 0.08), colour.darkened(0.12), 0.0, Vector3(0, 0, (b - a).angle()))
	k.details(false)
	for end: float in [-1.0, 1.0]:
		var outlines: Array[PackedVector3Array] = []
		for z: float in [-0.12, 0.12]:
			var ring := PackedVector3Array()
			for i in steps + 1:
				ring.append(Vector3(points[i].x * 0.965, maxf(points[i].y, 0.0), end * k.size.z / 2.0 + z))
			outlines.append(ring)
		k.loft("concrete", k.at, outlines, k.palette.wall)
		k.add_solid(Vector3(0, k.size.y * 0.42, end * k.size.z / 2.0), Vector3(k.size.x * 0.72, k.size.y * 0.84, 0.24))
		k.add_round("wood", Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, k.size.y * 0.5, end * k.size.z / 2.0 - 0.17)), PackedVector2Array([Vector2(k.size.y * 0.24, 0), Vector2(k.size.y * 0.24, 0.34)]), k.palette.trim, 14)
		k.add_round("stone", Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, k.size.y * 0.5, end * k.size.z / 2.0 - 0.19)), PackedVector2Array([Vector2(k.size.y * 0.19, 0), Vector2(k.size.y * 0.19, 0.38)]), Shapes.GLASS, 14)


## A flat roof over the pumps. Put posts under it. Kinds: 0 whole, 1 panels have fallen from its edge and its ceiling.
static func canopy(k: Shapes) -> void:
	k.usual(14.0, 1.1, 8.0)
	_canopy(k)


## The same, sloping up to the front like a raised wing.
static func canopy_wing(k: Shapes) -> void:
	k.usual(9.0, 0.7, 8.0)
	k.at = k.at * Shapes.spot(Vector3.ZERO, Vector3(-0.11, 0, 0))
	_canopy(k)


static func _canopy(k: Shapes) -> void:
	var wide := k.size.x
	var high := k.size.y
	var deep := k.size.z
	var colour := k.main(k.palette.accent)
	k.add_box("concrete", Vector3(0, high * 0.6, 0), Vector3(wide - 0.3, high * 0.5, deep - 0.3), k.palette.roof, 0.0)
	k.add_solid(Vector3(0, high / 2.0, 0), Vector3(wide, high, deep))
	for side: Array in [[Vector3(0, 0, deep / 2.0), 0.0, wide], [Vector3(0, 0, -deep / 2.0), PI, wide], [Vector3(-wide / 2.0, 0, 0), -PI / 2.0, deep], [Vector3(wide / 2.0, 0, 0), PI / 2.0, deep]]:
		var turn := Basis(Vector3.UP, side[1])
		var long: float = side[2]
		var count := maxi(roundi(long / 2.0), 1)
		for i in count:
			var x := -long / 2.0 + (i + 0.5) * long / count
			var tilt := Vector3.ZERO
			if k.variant == 1 and k.random.randf() < 0.16:
				if k.random.randf() < 0.5:
					# Only the frame behind it is left.
					k.add_box("metal", side[0] + turn * Vector3(x, high / 2.0, -0.05), Vector3(long / count, 0.08, 0.08), Shapes.RUST, 0.0, Vector3(0, side[1], 0))
					continue
				tilt = Vector3(0, 0, 0.16)
			var before := k.at
			k.at = k.at * Transform3D(turn, side[0] + turn * Vector3(x, 0, 0)) * Shapes.spot(Vector3.ZERO, tilt)
			k.add_box("metal", Vector3(0, high * 0.5, 0), Vector3(long / count - 0.02, high, 0.16), colour, 0.035)
			k.add_box("metal", Vector3(0, high * 0.30, 0.07), Vector3(long / count - 0.02, high * 0.2, 0.08), k.palette.trim, 0.02)
			k.at = before
		k.add_box("metal", side[0] + Vector3(0, high + 0.03, 0), Vector3(long + 0.2, 0.1, 0.3), colour.darkened(0.22), 0.03, Vector3(0, side[1], 0))
	# The underside: beams, panels and lamps.
	var beams := maxi(int(wide / 2.2), 2)
	for i in beams:
		k.add_box("metal", Vector3(-wide / 2.0 + (i + 0.5) * wide / beams, high * 0.3, 0), Vector3(0.16, 0.24, deep - 0.3), colour.darkened(0.4), 0.0)
	k.details(true)
	for i in beams - 1:
		for z: float in [-deep * 0.24, deep * 0.24]:
			var x := -wide / 2.0 + (i + 1.0) * wide / beams
			if k.variant == 1 and k.random.randf() < 0.3:
				# A lamp that hangs by its wire.
				k.add_bar("metal", Vector3(x, high * 0.3, z), Vector3(x + 0.1, high * 0.3 - 0.7, z), 0.015, Shapes.DARK, 3)
				k.add_box("metal", Vector3(x + 0.1, high * 0.3 - 0.75, z), Vector3(1.0, 0.12, 0.34), k.palette.trim, 0.03, Vector3(0.2, 0.3, 0.5))
			else:
				k.add_box("metal", Vector3(x, high * 0.28, z), Vector3(1.0, 0.14, 0.34), k.palette.trim, 0.03)
	k.details(false)


## Striped cloth over a window. Stand it at the height of its upper edge, against the wall.
static func awning(k: Shapes) -> void:
	k.usual(4.0, 0.9, 1.3)
	var count := maxi(roundi(k.size.x / 0.5), 2)
	for i in count:
		var x := -k.size.x / 2.0 + (i + 0.5) * k.size.x / count
		var colour := k.main(k.palette.accent) if i % 2 == 0 else k.palette.trim
		var wide := k.size.x / count
		var sag := k.random.randf_range(0.0, 0.05)
		k.add_box("concrete", Vector3(x, -k.size.y / 2.0, k.size.z / 2.0), Vector3(wide, 0.04, Vector2(k.size.y, k.size.z).length()), colour, 0.0, Vector3(atan2(k.size.y, k.size.z), 0, 0))
		if k.random.randf() < 0.88:
			k.add_box("concrete", Vector3(x, -k.size.y - 0.14 - sag, k.size.z), Vector3(wide - 0.03, 0.3, 0.035), colour.darkened(0.05), 0.0, Vector3(0.1, 0, 0))
	for side: float in [-1.0, 1.0]:
		k.add_bar("metal", Vector3(side * k.size.x / 2.0, -k.size.y, 0), Vector3(side * k.size.x / 2.0, -k.size.y, k.size.z), 0.025, Shapes.STEEL, 4)


## A post under a canopy or a porch. Kinds: 0 square with a painted foot, 1 a round steel post, 2 a leaning V.
static func post(k: Shapes) -> void:
	k.usual(0.6, 4.6)
	var high := k.size.y
	var wide := k.size.x
	var colour := k.main(k.palette.trim)
	if k.variant == 1:
		k.add_round("metal", Transform3D.IDENTITY, PackedVector2Array([Vector2(wide * 0.8, 0), Vector2(wide * 0.8, 0.12), Vector2(wide / 2.0, 0.2), Vector2(wide / 2.0, high)]), colour, 12)
	elif k.variant == 2:
		for side: float in [-1.0, 1.0]:
			k.add_bar("metal", Vector3(0, 0, 0), Vector3(side * 1.3, high, 0), wide * 0.32, colour, 10)
		k.add_box("concrete", Vector3(0, 0.15, 0), Vector3(wide * 1.6, 0.5, wide * 1.6), Shapes.CONCRETE, 0.08)
	else:
		k.add_box("concrete", Vector3(0, high / 2.0, 0), Vector3(wide, high, wide), colour, 0.07)
		k.add_box("metal", Vector3(0, 0.5, 0), Vector3(wide + 0.12, 1.0, wide + 0.12), k.palette.accent, 0.05)
		k.add_box("metal", Vector3(0, high - 0.15, 0), Vector3(wide + 0.24, 0.3, wide + 0.24), k.palette.accent.darkened(0.2), 0.05)
	k.add_solid(Vector3(0, high / 2.0, 0), Vector3(wide, high, wide))


## Steel stairs with a railing. They start at 0 and go up by "height" towards -z, over a length of "depth".
static func stairs(k: Shapes) -> void:
	k.usual(1.2, 3.44, 4.4)
	var high := k.size.y
	var deep := k.size.z
	var count := roundi(high / 0.21)
	var colour := k.main(Shapes.STEEL)
	for i in count:
		k.add_box("metal", Vector3(0, (i + 1.0) * high / count - 0.03, -(i + 0.5) * deep / count), Vector3(k.size.x, 0.05, deep / count + 0.06), colour.lightened(0.05 * (i % 2)), 0.0)
	var slope := atan2(high, deep)
	var long := Vector2(high, deep).length()
	var middle := Vector3(0, high / 2.0, -deep / 2.0)
	for side: float in [-1.0, 1.0]:
		var x := side * (k.size.x / 2.0 + 0.03)
		k.add_box("metal", middle + Vector3(x, -0.05, 0), Vector3(0.07, 0.26, long), k.palette.accent, 0.02, Vector3(slope, 0, 0))
		k.add_bar("metal", Vector3(x, 1.0, 0), Vector3(x, high + 1.0, -deep), 0.03, k.palette.accent, 6)
		for i in 5:
			var t := i / 4.0
			k.add_bar("metal", Vector3(x, t * high, -t * deep), Vector3(x, t * high + 1.0, -t * deep), 0.025, k.palette.accent, 5)
		k.add_solid(middle + Vector3(x, 0.5, 0), Vector3(0.06, 1.0, long), Vector3(slope, 0, 0))
	# You walk up a hidden slope, so that nobody gets stuck on a step.
	var down := Vector3(0, cos(slope), sin(slope)) * 0.1
	k.add_solid(middle - down, Vector3(k.size.x, 0.2, long + 0.1), Vector3(slope, 0, 0))


## Kinds: 0 steel, 1 wood, 2 a few bars are missing.
static func railing(k: Shapes) -> void:
	k.usual(3.0, 1.0)
	var part := "wood" if k.variant == 1 else "metal"
	var colour := k.main(Shapes.WOOD if k.variant == 1 else k.palette.accent)
	var count := maxi(roundi(k.size.x / 1.0), 1)
	for i in count + 1:
		k.add_box(part, Vector3(-k.size.x / 2.0 + i * k.size.x / count, k.size.y / 2.0, 0), Vector3(0.07, k.size.y, 0.07), colour, 0.015)
	for y: float in [k.size.y, k.size.y * 0.5]:
		if k.variant == 2 and y < k.size.y:
			continue
		k.add_box(part, Vector3(0, y, 0), Vector3(k.size.x + 0.07, 0.07, 0.06), colour, 0.015)
	k.add_solid(Vector3(0, k.size.y / 2.0, 0), Vector3(k.size.x, k.size.y, 0.08))


## Two or three steps in front of a door, going down from 0 towards +z.
static func doorstep(k: Shapes) -> void:
	k.usual(1.8, 0.3, 0.9)
	var count := maxi(roundi(k.size.y / 0.16), 1)
	for i in count:
		var top := -i * k.size.y / count
		k.add_box("concrete", Vector3(0, top - 0.4, (i + 0.5) * k.size.z / count), Vector3(k.size.x, 0.8, k.size.z / count), Shapes.CONCRETE.lightened(0.05), 0.03)
	var slope := atan2(k.size.y, k.size.z)
	k.add_solid(Vector3(0, -k.size.y / 2.0, k.size.z / 2.0) - Vector3(0, cos(slope), sin(slope)) * 0.15, Vector3(k.size.x, 0.3, Vector2(k.size.y, k.size.z).length()), Vector3(slope, 0, 0))


## An upper floor that is also the ceiling below it. Its top is at 0.
static func upper_floor(k: Shapes) -> void:
	k.usual(4.0, 0.2, 4.0)
	k.add_solid_box("concrete", Vector3(0, -k.size.y / 2.0, 0), k.size, k.main(k.palette.floor.darkened(0.1)), 0.0)


## A concrete ramp, for bikes. It goes down from 0 by "height" towards +z.
static func ramp(k: Shapes) -> void:
	k.usual(4.0, 0.2, 1.2)
	var s := k.size
	var slope := atan2(s.y, s.z)
	var long := Vector2(s.y, s.z).length()
	var middle := Vector3(0, -s.y / 2.0, s.z / 2.0) - Vector3(0, cos(slope), sin(slope)) * 0.1
	k.add_solid_box("concrete", middle, Vector3(s.x, 0.2, long + 0.06), Shapes.CONCRETE.lightened(0.04), 0.02, Vector3(slope, 0, 0))


## The low wall along the edge of a flat roof, in the same look as roof_flat.
static func parapet(k: Shapes) -> void:
	k.usual(4.0, 0.74)
	k.add_solid_box("concrete", Vector3(0, k.size.y / 2.0, 0), Vector3(k.size.x, k.size.y, 0.26), k.main(k.palette.accent), 0.05)
	k.add_box("concrete", Vector3(0, k.size.y + 0.05, 0), Vector3(k.size.x + 0.14, 0.13, 0.4), k.palette.trim, 0.04)


## The roof of an old factory: a row of slopes along x, with windows in the steep sides.
static func roof_saw(k: Shapes) -> void:
	k.usual(12.0, 2.0, 10.0)
	var s := k.size
	var teeth := maxi(roundi(s.x / 4.0), 1)
	var long := s.x / teeth
	var deep := s.z + 0.5
	var colour := k.main(k.palette.roof)
	var slope := atan2(s.y, long)
	for i in teeth:
		var left := -s.x / 2.0 + i * long
		var run := Vector2(long, s.y).length()
		k.add_solid_box("metal", Vector3(left + long / 2.0, s.y / 2.0 + 0.06, 0), Vector3(run + 0.1, 0.12, deep), colour, 0.02, Vector3(0, 0, slope))
		k.details(true)
		for r in int(deep / 0.9):
			k.add_box("metal", Vector3(left + long / 2.0, s.y / 2.0 + 0.14, -deep / 2.0 + (r + 0.5) * 0.9), Vector3(run, 0.05, 0.07), colour.darkened(0.12), 0.0, Vector3(0, 0, slope))
		k.details(false)
		var right := left + long
		k.add_solid(Vector3(right - 0.05, s.y / 2.0, 0), Vector3(0.1, s.y, deep))
		for y: float in [0.1, s.y - 0.08]:
			k.add_box("wood", Vector3(right, y, 0), Vector3(0.18, 0.24, deep), k.palette.accent, 0.03)
		var panes := maxi(int(s.z / 1.6), 1)
		for p in panes + 1:
			k.add_box("wood", Vector3(right, s.y / 2.0, (float(p) / panes - 0.5) * (deep - 0.1)), Vector3(0.12, s.y, 0.1), k.palette.accent, 0.0)
		for p in panes:
			if k.random.randf() < 0.3:
				continue
			k.add_box("stone", Vector3(right, s.y / 2.0, ((p + 0.5) / panes - 0.5) * (deep - 0.1)), Vector3(0.04, s.y - 0.3, deep / panes - 0.12), Shapes.GLASS.lightened(0.05 * (p % 3)), 0.0)
		for end: float in [-1.0, 1.0]:
			var outlines: Array[PackedVector3Array] = []
			for z: float in [-0.12, 0.12]:
				outlines.append(PackedVector3Array([Vector3(left, 0, end * s.z / 2.0 + z), Vector3(right - 0.02, 0, end * s.z / 2.0 + z), Vector3(right - 0.02, s.y, end * s.z / 2.0 + z)]))
				outlines[-1].reverse()
			k.loft("concrete", k.at, outlines, k.palette.wall)


## A roof with two sides, for houses. The ridge runs along x. Kinds: 0 iron, 1 wooden shingles.
static func roof_gable(k: Shapes) -> void:
	k.usual(8.0, 2.2, 6.0)
	var s := k.size
	var part := "wood" if k.variant == 1 else "metal"
	var colour := k.main(Shapes.WOOD.darkened(0.15) if k.variant == 1 else k.palette.accent)
	var angle := atan2(s.y, s.z / 2.0)
	var out := s.z / 2.0 + 0.5
	var long := s.x + 1.0
	for side: float in [-1.0, 1.0]:
		var rows := 7 if k.variant == 1 and not k.simple else 1
		for r in rows:
			var z := (r + 0.5) * out / rows
			k.add_box(part, Vector3(0, s.y - tan(angle) * z + 0.12, side * z), Vector3(long, 0.13, out / rows / cos(angle) + 0.06), colour.darkened(0.05 * (r % 2)), 0.02, Vector3(side * (angle - (0.06 if rows > 1 else 0.0)), 0, 0))
		k.add_solid(Vector3(0, s.y - tan(angle) * out / 2.0 + 0.1, side * out / 2.0), Vector3(long, 0.14, out / cos(angle)), Vector3(side * angle, 0, 0))
		var outlines: Array[PackedVector3Array] = []
		for x: float in [side * s.x / 2.0 - 0.12, side * s.x / 2.0 + 0.12]:
			outlines.append(PackedVector3Array([Vector3(x, 0, -s.z / 2.0), Vector3(x, 0, s.z / 2.0), Vector3(x, s.y, 0)]))
		k.loft("concrete", k.at, outlines, k.palette.wall)
	k.add_box(part, Vector3(0, s.y + 0.2, 0), Vector3(long + 0.1, 0.16, 0.36), colour.darkened(0.15), 0.04)


static func chimney(k: Shapes) -> void:
	k.usual(0.9, 2.4, 0.9)
	k.add_solid_box("concrete", Vector3(0, k.size.y / 2.0, 0), k.size, k.main(Shapes.BRICK), 0.05)
	k.add_box("concrete", Vector3(0, k.size.y, 0), Vector3(k.size.x + 0.2, 0.2, k.size.z + 0.2), k.palette.trim, 0.05)
	k.add_round("concrete", Shapes.spot(Vector3(0, k.size.y + 0.1, 0)), PackedVector2Array([Vector2(0.2, 0), Vector2(0.16, 0.4)]), Shapes.BRICK.darkened(0.1), 10)
