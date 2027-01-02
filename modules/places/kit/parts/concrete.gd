extends RefCounted
## The heavy, weathered concrete of the big old structures, with faded paint on it.

const Shapes := preload("res://modules/places/kit/shapes.gd")


## A thick concrete deck over the pumps or a loading bay, with steel beams below. Its lower edge is at 0.
## Kinds: 0 whole, 1 a corner has broken off at +x.
static func deck(k: Shapes) -> void:
	k.usual(16.0, 1.2, 9.0)
	var s := k.size
	var colour := k.main(k.palette.trim)
	var count := maxi(roundi(s.x / 4.0), 1)
	var long := s.x / count
	for side: float in [-1.0, 1.0]:
		for i in count:
			var is_broken := k.variant == 1 and i == count - 1 and side > 0.0
			var x := -s.x / 2.0 + (i + 0.5) * long
			var wide := long * 0.55 if is_broken else long
			if is_broken:
				x -= long * 0.225
			var out := k.random.randf_range(-0.03, 0.05)
			k.add_box("concrete", Vector3(x, s.y / 2.0, side * (s.z / 2.0 - 0.25 + out)), Vector3(wide - 0.05, s.y, 0.5), colour.darkened(k.random.randf() * 0.07), 0.07)
			k.add_box("concrete", Vector3(x, s.y + 0.02, side * (s.z / 2.0 - 0.2 + out)), Vector3(wide - 0.05, 0.16, 0.66), colour.darkened(0.12), 0.05)
			if is_broken:
				_broken_end(k, Vector3(x + wide / 2.0, 0, side * (s.z / 2.0 - 0.25)), s.y, colour)
	for side: float in [-1.0, 1.0]:
		var deep := s.z - 1.0
		k.add_box("concrete", Vector3(side * (s.x / 2.0 - 0.25), s.y / 2.0, 0), Vector3(0.5, s.y, deep), colour.darkened(0.05), 0.07)
		k.add_box("concrete", Vector3(side * (s.x / 2.0 - 0.2), s.y + 0.02, 0), Vector3(0.66, 0.16, deep), colour.darkened(0.12), 0.05)
	k.add_box("concrete", Vector3(0, s.y * 0.72, 0), Vector3(s.x - 0.6, s.y * 0.4, s.z - 0.6), k.palette.roof, 0.0)
	k.add_solid(Vector3(0, s.y / 2.0, 0), s)
	# Steel below, as on a bridge.
	var steel := k.palette.accent.darkened(0.45).lerp(Shapes.DARK, 0.35)
	for z: float in [-s.z * 0.27, s.z * 0.27]:
		_beam(k, Vector3(0, s.y * 0.28, z), s.x - 1.0, 0.5, 0.0, steel.lightened(0.05))
	var cross := maxi(int(s.x / 2.0), 2)
	for i in cross:
		_beam(k, Vector3(-s.x / 2.0 + (i + 0.5) * s.x / cross, s.y * 0.4, 0), s.z - 1.0, 0.3, PI / 2.0, steel)
	k.details(true)
	for i in int(s.x / 5.0):
		# Old wires that hang down.
		var x := k.random.randf_range(-0.42, 0.42) * s.x
		var z := k.random.randf_range(-0.35, 0.35) * s.z
		k.add_cable(Vector3(x, s.y * 0.3, z), Vector3(x + k.random.randf_range(0.8, 2.0), s.y * 0.3, z + 0.3), k.random.randf_range(0.4, 0.9), 0.018)
	k.details(false)


static func _beam(k: Shapes, place: Vector3, long: float, high: float, turn: float, colour: Color) -> void:
	k.add_box("metal", place, Vector3(long, high, 0.07), colour, 0.0, Vector3(0, turn, 0))
	for side: float in [-1.0, 1.0]:
		k.add_box("metal", place + Vector3.UP * side * high / 2.0, Vector3(long, 0.05, 0.3), colour.lightened(0.06), 0.0, Vector3(0, turn, 0))


## Jagged lumps and bare steel rods where concrete broke off, towards +x.
static func _broken_end(k: Shapes, place: Vector3, high: float, colour: Color) -> void:
	for i in 5:
		var y := (i + 0.5) * high / 5.0
		k.add_box("concrete", place + Vector3(k.random.randf_range(-0.1, 0.25), y, 0), Vector3(0.5, high / 4.2, 0.46), colour.darkened(0.1 + 0.05 * (i % 2)), 0.06, Vector3(0.1, 0.1, k.random.randf_range(-0.4, 0.4)))
	for i in 5:
		var from := place + Vector3(0.1, (i + 0.5) * high / 5.0, k.random.randf_range(-0.15, 0.15))
		var bend := from + Vector3(0.45, k.random.randf_range(-0.05, 0.1), 0)
		k.add_line("metal", PackedVector3Array([from, bend, bend + Vector3(0.35, k.random.randf_range(-0.35, 0.05), k.random.randf_range(-0.1, 0.1))]), 0.025, Shapes.RUST, 5)


## A heavy pier. Kinds: 0 bare, 1 its front (+z) painted with the triangle, 2 painted all around,
## 3 its front painted without the triangle.
static func pier(k: Shapes) -> void:
	k.usual(1.5, 4.8, 1.2)
	var s := k.size
	var colour := k.main(k.palette.trim.darkened(0.08))
	k.add_solid_box("concrete", Vector3(0, s.y / 2.0 - 0.2, 0), Vector3(s.x, s.y + 0.4, s.z), colour, 0.09)
	k.add_box("concrete", Vector3(0, 0.1, 0), Vector3(s.x + 0.24, 0.5, s.z + 0.24), colour.darkened(0.1), 0.08)
	k.add_box("concrete", Vector3(0, s.y - 0.2, 0), Vector3(s.x + 0.3, 0.4, s.z + 0.3), colour.darkened(0.06), 0.07)
	if k.variant == 0:
		return
	var faces := 4 if k.variant == 2 else 1
	for i in faces:
		var before := k.at
		k.at = k.at * Shapes.spot(Vector3.ZERO, Vector3(0, i * PI / 2.0, 0))
		var wide := s.x if i % 2 == 0 else s.z
		var out := s.z if i % 2 == 0 else s.x
		_paint(k, Rect2(-wide / 2.0 + 0.07, 0.36, wide - 0.14, s.y - 0.82), out / 2.0 + 0.012, colour)
		if i % 2 == 0 and k.variant != 3:
			_triangle(k, Vector3(0, s.y * 0.58, out / 2.0 + 0.03), wide * 0.68)
		k.at = before


## Faded paint on a wall, 2 to 3 cm in front of it. Kinds: 0 paint and the triangle, 1 only paint, 2 only the triangle.
static func paint(k: Shapes) -> void:
	k.usual(2.2, 2.6)
	if k.variant != 2:
		_paint(k, Rect2(-k.size.x / 2.0, 0, k.size.x, k.size.y), 0.02, k.palette.wall)
	if k.variant != 1:
		_triangle(k, Vector3(0, k.size.y * 0.52, 0.035), minf(k.size.x, k.size.y) * 0.66)


static func _paint(k: Shapes, area: Rect2, z: float, below: Color) -> void:
	var colour := k.palette.accent if k.own_colour.a <= 0.0 else k.own_colour
	var middle := area.get_center()
	k.add_box("metal", Vector3(middle.x, middle.y, z - 0.04), Vector3(area.size.x, area.size.y, 0.08), colour, 0.0)
	# Paint that came off, mostly along the edges.
	k.details(true)
	for i in int((area.size.x + area.size.y) * 2.2):
		var along := k.random.randf()
		var place := Vector2(area.position.x + along * area.size.x, area.position.y if i % 2 else area.end.y)
		if i % 3 == 0:
			place = Vector2(area.position.x if i % 2 else area.end.x, area.position.y + along * area.size.y)
		var half := Vector2(k.random.randf_range(0.05, 0.22), k.random.randf_range(0.05, 0.3))
		place = place.clamp(area.position + half, area.end - half)
		var points := PackedVector3Array()
		for c in 6:
			var angle := -TAU * c / 6.0 + 0.3
			points.append(Vector3(place.x + cos(angle) * half.x * k.random.randf_range(0.6, 1.0), place.y + sin(angle) * half.y * k.random.randf_range(0.6, 1.0), z + 0.004))
		k.add_flat("concrete", points, below.darkened(0.04))
	k.details(false)


## The mark on old fuel stations: a white triangle with a notch in its foot.
static func _triangle(k: Shapes, middle: Vector3, wide: float) -> void:
	var half := wide / 2.0
	var high := wide * 0.9
	var low := middle.y - high * 0.45
	var colour := k.palette.sign_text
	var tip := Vector3(0, low + high, middle.z)
	var notch := Vector3(0, low + high * 0.34, middle.z)
	k.add_flat("metal", PackedVector3Array([Vector3(-half, low, middle.z), tip, notch, Vector3(-half * 0.34, low, middle.z)]), colour)
	k.add_flat("metal", PackedVector3Array([tip, Vector3(half, low, middle.z), Vector3(half * 0.34, low, middle.z), notch]), colour.darkened(0.03))


## A block of concrete left lying around, good to hide behind. Kinds: 0 square, 1 with a sloping side.
static func block(k: Shapes) -> void:
	k.usual(2.4, 1.2, 1.3)
	var s := k.size
	var colour := k.main(Shapes.CONCRETE.lightened(0.06))
	if k.variant == 1:
		var outlines: Array[PackedVector3Array] = []
		for z: float in [-s.z / 2.0, s.z / 2.0]:
			outlines.append(PackedVector3Array([Vector3(-s.x / 2.0, -0.2, z), Vector3(-s.x / 2.0, s.y, z), Vector3(s.x * 0.22, s.y, z), Vector3(s.x / 2.0, -0.2, z)]))
		k.loft("concrete", k.at, outlines, colour)
	else:
		k.add_box("concrete", Vector3(0, s.y / 2.0 - 0.1, 0), Vector3(s.x, s.y + 0.2, s.z), colour, 0.1)
	k.add_solid(Vector3(0, s.y / 2.0, 0), s)


## A low concrete barrier for along a road.
static func barrier(k: Shapes) -> void:
	k.usual(3.0, 0.85, 0.6)
	var s := k.size
	var outlines: Array[PackedVector3Array] = []
	for x: float in [s.x / 2.0, -s.x / 2.0]:
		outlines.append(PackedVector3Array([Vector3(x, -0.1, -s.z / 2.0), Vector3(x, 0.2, -s.z / 2.0), Vector3(x, 0.38, -s.z * 0.24), Vector3(x, s.y, -s.z * 0.17), Vector3(x, s.y, s.z * 0.17), Vector3(x, 0.38, s.z * 0.24), Vector3(x, 0.2, s.z / 2.0), Vector3(x, -0.1, s.z / 2.0)]))
	k.loft("concrete", k.at, outlines, k.main(Shapes.CONCRETE.lightened(0.08)))
	k.add_solid(Vector3(0, s.y / 2.0, 0), Vector3(s.x, s.y, s.z * 0.7))


## A bare frame of steel and concrete that was never finished or has come apart, for on top of a roof.
static func frame(k: Shapes) -> void:
	k.usual(4.0, 3.0, 4.0)
	var s := k.size
	var colour := k.main(k.palette.trim.darkened(0.06))
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			var high := s.y * (0.62 if x > 0.0 and z > 0.0 else 1.0)
			k.add_solid_box("concrete", Vector3(x * s.x, high / 2.0, z * s.z), Vector3(0.42, high, 0.42), colour, 0.06)
			if high < s.y:
				for i in 4:
					var from := Vector3(x * s.x + (i % 2 - 0.5) * 0.24, high, z * s.z + (i / 2 - 0.5) * 0.24)
					k.add_bar("metal", from, from + Vector3(k.random.randf_range(-0.15, 0.15), 0.7, k.random.randf_range(-0.15, 0.15)), 0.022, Shapes.RUST, 5)
	k.add_solid_box("concrete", Vector3(0, s.y, -s.z / 2.0), Vector3(s.x + 0.42, 0.45, 0.46), colour.darkened(0.05), 0.06)
	k.add_solid_box("concrete", Vector3(-s.x / 2.0, s.y, 0), Vector3(0.46, 0.45, s.z), colour.darkened(0.05), 0.06)


## Bold paint on a wall. Kinds: 0 two stripes that bend down, 1 large letters or a number (text),
## 2 slanted stripes.
static func wall_stripes(k: Shapes) -> void:
	k.usual(4.0, 2.2)
	var s := k.size
	var first := k.main(k.palette.accent)
	if k.variant == 1:
		k.add_text("metal", Shapes.spot(Vector3(0, 0, 0.0)), k.text if k.text else "07", s.y, first, 0.02)
	elif k.variant == 2:
		for i in int(s.x / 0.7):
			var x := -s.x / 2.0 + i * 0.7
			k.add_flat("metal", PackedVector3Array([Vector3(x, 0, 0.012), Vector3(x + s.y * 0.5, s.y, 0.012), Vector3(x + s.y * 0.5 + 0.34, s.y, 0.012), Vector3(x + 0.34, 0, 0.012)]), first if i % 2 else k.palette.second)
	else:
		for i in 2:
			var wide := s.y * 0.16
			var y := s.y * (0.92 - i * 0.22)
			var turn := s.x * (0.28 - i * 0.055) - s.y * 0.1
			var paint := first if i == 0 else k.palette.second
			k.add_flat("metal", PackedVector3Array([Vector3(-s.x / 2.0, y - wide, 0.012), Vector3(-s.x / 2.0, y, 0.012), Vector3(turn, y, 0.012), Vector3(turn - wide * 0.42, y - wide, 0.012)]), paint)
			var low := s.y * 0.25
			k.add_flat("metal", PackedVector3Array([Vector3(turn - wide * 0.42, y - wide, 0.012), Vector3(turn, y, 0.012), Vector3(turn + y - low, low, 0.012), Vector3(turn + y - low - wide * 1.42, low, 0.012)]), paint)
