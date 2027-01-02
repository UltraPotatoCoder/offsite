extends RefCounted
## What stands around a building. Everything faces +z and stands on 0.

const Shapes := preload("res://modules/places/kit/shapes.gd")


## The raised kerb that pumps stand on.
static func pump_island(k: Shapes) -> void:
	k.usual(5.0, 0.24, 1.3)
	k.add_solid_box("concrete", Vector3(0, k.size.y / 2.0 - 0.2, 0), Vector3(k.size.x - k.size.z, k.size.y + 0.4, k.size.z), Shapes.CONCRETE.lightened(0.1), 0.06)
	for side: float in [-1.0, 1.0]:
		k.add_round("concrete", Shapes.spot(Vector3(side * (k.size.x - k.size.z) / 2.0, -0.2, 0)), PackedVector2Array([Vector2(k.size.z / 2.0, 0), Vector2(k.size.z / 2.0, k.size.y + 0.34), Vector2(k.size.z / 2.0 - 0.06, k.size.y + 0.4)]), k.palette.accent, 14)
		k.add_solid_post(Vector3(side * (k.size.x - k.size.z) / 2.0, 0, 0), k.size.z / 2.0, k.size.y)
		# A hoop against cars.
		var x := side * (k.size.x / 2.0 - 0.2)
		k.add_line("metal", PackedVector3Array([Vector3(x, 0, -0.45), Vector3(x, 0.75, -0.45), Vector3(x, 0.9, -0.3), Vector3(x, 0.9, 0.3), Vector3(x, 0.75, 0.45), Vector3(x, 0, 0.45)]), 0.055, k.palette.trim, 8)
		k.add_solid(Vector3(x, 0.45, 0), Vector3(0.12, 0.9, 1.0))


## Kinds: 0 whole, 1 its hose lies on the ground, 2 broken open.
static func pump(k: Shapes) -> void:
	k.usual(0.9, 1.75, 0.6)
	var s := k.size
	var paint := k.main(k.palette.accent)
	k.add_box("metal", Vector3(0, 0.08, 0), Vector3(s.x + 0.1, 0.16, s.z + 0.1), Shapes.DARK, 0.03)
	k.add_solid_box("metal", Vector3(0, s.y / 2.0, 0), Vector3(s.x, s.y, s.z), paint, 0.09)
	k.add_box("metal", Vector3(0, s.y + 0.16, 0), Vector3(s.x + 0.06, 0.34, s.z + 0.06), k.palette.trim, 0.08)
	k.add_box("metal", Vector3(0, s.y * 0.53, 0), Vector3(s.x + 0.03, 0.12, s.z + 0.03), k.palette.trim, 0.03)
	for side: float in [-1.0, 1.0]:
		var z := side * s.z / 2.0
		k.add_box("metal", Vector3(0, s.y * 0.77, z), Vector3(s.x * 0.72, s.y * 0.28, 0.06), Shapes.DARK, 0.02)
		k.details(true)
		for row in 2:
			k.add_box("metal", Vector3(0, s.y * 0.82 - row * 0.19, z + side * 0.03), Vector3(s.x * 0.56, 0.13, 0.03), Color("c3c8b4"), 0.01)
			for i in 4:
				k.add_box("metal", Vector3(-0.15 + i * 0.1, s.y * 0.82 - row * 0.19, z + side * 0.045), Vector3(0.05, 0.08, 0.015), Shapes.DARK, 0.0)
		if k.variant == 2 and side > 0.0:
			k.add_box("metal", Vector3(0, s.y * 0.28, z), Vector3(s.x * 0.7, s.y * 0.36, 0.02), Shapes.DARK, 0.0)
			k.add_box("metal", Vector3(s.x * 0.4, s.y * 0.28, z + 0.28), Vector3(0.03, s.y * 0.36, s.x * 0.6), paint.darkened(0.15), 0.01, Vector3(0, 0.25, 0))
			for i in 3:
				k.add_cable(Vector3(-0.2 + i * 0.15, s.y * 0.42, z), Vector3(-0.25 + i * 0.25, 0.1, z + 0.2), 0.12, 0.014, [Shapes.RUST, Color("c08a3e"), Shapes.STEEL][i])
		else:
			k.add_box("metal", Vector3(0, s.y * 0.26, z), Vector3(s.x * 0.7, s.y * 0.34, 0.04), paint.darkened(0.12), 0.015)
		k.details(false)
	# A nozzle in its holder, with a hose.
	var x := s.x / 2.0
	k.add_box("metal", Vector3(x + 0.05, s.y * 0.66, 0), Vector3(0.12, 0.34, 0.2), Shapes.DARK, 0.03)
	if k.variant == 1:
		k.add_line("metal", PackedVector3Array([Vector3(x, s.y * 0.8, 0.1), Vector3(x + 0.22, 1.0, 0.15), Vector3(x + 0.25, 0.3, 0.3), Vector3(x + 0.35, 0.04, 0.6), Vector3(x + 0.1, 0.04, 1.1), Vector3(x - 0.5, 0.04, 1.3), Vector3(x - 0.8, 0.05, 1.05)]), 0.032, Shapes.TYRE, 7)
		_nozzle(k, Shapes.spot(Vector3(x - 0.85, 0.07, 1.0), Vector3(1.4, 0.8, 0)))
	else:
		k.add_line("metal", PackedVector3Array([Vector3(x, s.y * 0.86, -0.12), Vector3(x + 0.2, s.y * 0.7, -0.1), Vector3(x + 0.27, 0.55, -0.02), Vector3(x + 0.24, 0.32, 0.08), Vector3(x + 0.17, 0.45, 0.14), Vector3(x + 0.12, s.y * 0.58, 0.08)]), 0.032, Shapes.TYRE, 7)
		_nozzle(k, Shapes.spot(Vector3(x + 0.13, s.y * 0.66, 0.02), Vector3(0, 0, 0.1)))


static func _nozzle(k: Shapes, place: Transform3D) -> void:
	var before := k.at
	k.at = k.at * place
	k.details(true)
	k.add_box("metal", Vector3.ZERO, Vector3(0.07, 0.26, 0.09), Shapes.DARK.lightened(0.1), 0.02)
	k.add_bar("metal", Vector3(0, 0.1, 0.03), Vector3(0, 0.18, 0.2), 0.02, Shapes.STEEL, 6)
	k.details(false)
	k.at = before


## Kinds: 0 a stack, 1 a stack that fell over, 2 a row in a rack, 3 one on its own, grown in.
static func tyres(k: Shapes) -> void:
	k.usual(0.7, 0.0)
	var r := k.size.x / 2.0
	if k.variant == 2:
		for i in 6:
			_tyre(k, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3((i - 2.5) * 0.27 + 0.1, r + 0.14, 0)), r)
		for z: float in [-0.2, 0.2]:
			k.add_bar("metal", Vector3(-0.95, 0.14, z), Vector3(0.95, 0.14, z), 0.03, k.palette.accent, 6)
			for x: float in [-0.95, 0.95]:
				k.add_bar("metal", Vector3(x, 0, z), Vector3(x, 0.5, z), 0.03, k.palette.accent, 6)
		k.add_solid(Vector3(0, r + 0.1, 0), Vector3(1.9, r * 2.0, r * 2.0))
		return
	var count: int = [5, 3, 0, 1][mini(k.variant, 3)]
	for i in count:
		_tyre(k, Shapes.spot(Vector3(k.random.randf_range(-0.05, 0.05), i * 0.235, k.random.randf_range(-0.05, 0.05)), Vector3(0, k.random.randf() * 3.0, 0)), r)
	k.add_solid_post(Vector3.ZERO, r, count * 0.235)
	if k.variant == 1:
		_tyre(k, Shapes.spot(Vector3(r * 2.1, 0.03, 0.15), Vector3(0, 0, 0.05)), r)
		_tyre(k, Shapes.spot(Vector3(r * 1.75, 0.3, -0.2), Vector3(0.1, 0, -0.55)), r)


static func _tyre(k: Shapes, place: Transform3D, r: float) -> void:
	# The last rings go back inside, which leaves the hole.
	k.add_round("metal", place, PackedVector2Array([Vector2(r * 0.55, 0.05), Vector2(r * 0.62, 0.0), Vector2(r * 0.9, 0.0), Vector2(r, 0.05), Vector2(r, 0.18), Vector2(r * 0.9, 0.23), Vector2(r * 0.62, 0.23), Vector2(r * 0.55, 0.17), Vector2(r * 0.55, 0.06)]), Shapes.TYRE.lightened(0.05), 14)


## Oil drums. Kinds: 0 three together, 1 one on its side, 2 one with a fire in it, for warmth.
static func drums(k: Shapes) -> void:
	k.usual(0.6, 0.88)
	var paints: Array[Color] = [k.main(k.palette.accent), Color("4f6d74"), Shapes.RUST]
	if k.variant == 0:
		for i in 3:
			_drum(k, Shapes.spot([Vector3(-0.34, 0, 0.1), Vector3(0.34, 0, 0), Vector3(0.05, 0, -0.55)][i], Vector3(0, i, 0)), paints[i])
			k.add_solid_post([Vector3(-0.34, 0, 0.1), Vector3(0.34, 0, 0), Vector3(0.05, 0, -0.55)][i], 0.3, k.size.y)
	elif k.variant == 1:
		_drum(k, Shapes.spot(Vector3(-0.44, 0.29, 0), Vector3(0, 0.3, -PI / 2.0)), paints[0])
		k.add_solid(Vector3(0, 0.29, 0), Vector3(0.9, 0.58, 0.58), Vector3(0, 0.3, 0))
	else:
		_drum(k, Transform3D.IDENTITY, Shapes.RUST.darkened(0.2))
		for i in 4:
			k.add_box("wood", Vector3(cos(i * 1.6) * 0.1, 0.92, sin(i * 1.6) * 0.1), Vector3(0.09, 0.5, 0.07), Color("3a3029"), 0.01, Vector3(0.35 * sin(i * 1.6), i, 0.35 * cos(i * 1.6)))
		k.add_solid_post(Vector3.ZERO, 0.3, k.size.y)


static func _drum(k: Shapes, place: Transform3D, colour: Color) -> void:
	var r := k.size.x / 2.0
	var h := k.size.y
	var ring := r + 0.022
	k.add_round("metal", place, PackedVector2Array([Vector2(ring, 0), Vector2(ring, 0.03), Vector2(r, 0.05), Vector2(r, h * 0.32), Vector2(ring, h * 0.34), Vector2(r, h * 0.36), Vector2(r, h * 0.65), Vector2(ring, h * 0.67), Vector2(r, h * 0.69), Vector2(r, h - 0.05), Vector2(ring, h - 0.03), Vector2(ring, h), Vector2(r - 0.02, h), Vector2(r - 0.03, h - 0.04)]), colour, 14)


static func bench(k: Shapes) -> void:
	k.usual(1.8, 0.45, 0.5)
	for side: float in [-1.0, 1.0]:
		k.add_box("concrete", Vector3(side * (k.size.x / 2.0 - 0.2), k.size.y / 2.0 - 0.03, 0), Vector3(0.14, k.size.y - 0.04, k.size.z), Shapes.CONCRETE, 0.03)
		k.add_box("metal", Vector3(side * (k.size.x / 2.0 - 0.2), k.size.y + 0.2, -k.size.z / 2.0 + 0.02), Vector3(0.07, 0.6, 0.06), Shapes.DARK, 0.01, Vector3(-0.15, 0, 0))
	for i in 3:
		k.add_box("wood", Vector3(0, k.size.y, -k.size.z / 2.0 + 0.1 + i * 0.165), Vector3(k.size.x, 0.055, 0.14), k.main(Shapes.WOOD).lightened(0.04 * (i % 2)), 0.015)
	for i in 2:
		k.add_box("wood", Vector3(0, k.size.y + 0.2 + i * 0.18, -k.size.z / 2.0 - 0.03 * i), Vector3(k.size.x, 0.14, 0.05), k.main(Shapes.WOOD), 0.015, Vector3(-0.15, 0, 0))
	k.add_solid(Vector3(0, k.size.y / 2.0, 0), k.size)


## A machine with drinks. Kinds: 0 whole, 1 its door is open and it is empty.
static func drinks_machine(k: Shapes) -> void:
	k.usual(1.05, 1.95, 0.8)
	var s := k.size
	var paint := k.main(k.palette.accent)
	k.add_solid_box("metal", Vector3(0, s.y / 2.0 + 0.04, 0), s, paint, 0.07)
	var front := s.z / 2.0
	k.add_box("metal", Vector3(-0.12, s.y * 0.6, front), Vector3(s.x * 0.66, s.y * 0.66, 0.04), Shapes.DARK, 0.02)
	k.add_box("metal", Vector3(0, s.y * 0.12, front), Vector3(s.x * 0.7, 0.2, 0.05), Shapes.DARK, 0.02)
	k.details(true)
	for row in 4:
		k.add_box("metal", Vector3(-0.12, s.y * 0.34 + row * 0.3, front + 0.03), Vector3(s.x * 0.62, 0.03, 0.06), Shapes.STEEL, 0.0)
		for i in 4:
			if k.random.randf() < (0.85 if k.variant == 1 else 0.35):
				continue
			k.add_round("metal", Shapes.spot(Vector3(-0.36 + i * 0.16, s.y * 0.34 + row * 0.3 + 0.015, front + 0.03)), PackedVector2Array([Vector2(0.045, 0), Vector2(0.045, 0.15), Vector2(0.03, 0.17)]), [Color("c08a3e"), Color("5f7f86"), k.palette.trim, Color("7d9a52")][(i + row) % 4], 8)
	k.add_box("metal", Vector3(s.x * 0.37, s.y * 0.62, front + 0.02), Vector3(0.16, 0.4, 0.04), k.palette.trim, 0.01)
	k.details(false)
	if k.variant == 1:
		k.add_box("metal", Vector3(-s.x / 2.0 - 0.3, s.y / 2.0 + 0.04, front + 0.38), Vector3(s.x, s.y * 0.94, 0.07), paint.darkened(0.1), 0.02, Vector3(0, 0.95, 0))


## A phone box. Kinds: 0 whole, 1 leaning with its glass gone.
static func phone_box(k: Shapes) -> void:
	k.usual(1.0, 2.5, 1.0)
	if k.variant == 1:
		k.at = k.at * Shapes.spot(Vector3.ZERO, Vector3(0.03, 0, 0.07))
	var s := k.size
	var paint := k.main(k.palette.accent)
	k.add_box("concrete", Vector3(0, 0.02, 0), Vector3(s.x + 0.14, 0.2, s.z + 0.14), Shapes.CONCRETE, 0.03)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.add_box("metal", Vector3(x * (s.x / 2.0 - 0.05), s.y / 2.0, z * (s.z / 2.0 - 0.05)), Vector3(0.1, s.y, 0.1), paint, 0.02)
	k.add_box("metal", Vector3(0, s.y, 0), Vector3(s.x + 0.12, 0.34, s.z + 0.12), paint, 0.07)
	k.add_box("metal", Vector3(0, s.y + 0.2, 0), Vector3(s.x - 0.16, 0.12, s.z - 0.16), paint.darkened(0.15), 0.05)
	k.add_text("metal", Shapes.spot(Vector3(0, s.y - 0.09, s.z / 2.0 + 0.05)), "PHONE", 0.18, k.palette.sign_text, 0.03)
	for side in 3:
		var turn := PI / 2.0 * (side + 1)
		var before := k.at
		k.at = k.at * Shapes.spot(Vector3.ZERO, Vector3(0, turn, 0))
		for y: float in [0.5, 1.15, 1.8]:
			k.add_box("metal", Vector3(0, y, s.z / 2.0 - 0.05), Vector3(s.x - 0.1, 0.07, 0.06), paint, 0.01)
		k.add_box("metal", Vector3(0, 0.3, s.z / 2.0 - 0.05), Vector3(s.x - 0.1, 0.4, 0.05), paint.darkened(0.1), 0.0)
		k.at = before
		k.add_solid(Basis(Vector3.UP, turn) * Vector3(0, s.y / 2.0, s.z / 2.0 - 0.05), Vector3(s.x, s.y, 0.08), Vector3(0, turn, 0))
	k.details(true)
	k.add_box("metal", Vector3(0, 1.35, -s.z / 2.0 + 0.16), Vector3(0.36, 0.55, 0.18), Shapes.DARK, 0.03)
	k.add_box("metal", Vector3(-0.1, 1.4, -s.z / 2.0 + 0.3), Vector3(0.07, 0.3, 0.08), Shapes.DARK.lightened(0.15), 0.02)
	k.add_cable(Vector3(-0.1, 1.25, -s.z / 2.0 + 0.3), Vector3(0.1, 1.15, -s.z / 2.0 + 0.26), 0.3, 0.012)
	k.details(false)


## Kinds: 0 a dumpster, 1 a bin with a lid, 2 a skip full of scrap.
static func bin(k: Shapes) -> void:
	if k.variant == 1:
		k.usual(0.56, 0.95)
		k.add_round("metal", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.24, 0), Vector2(0.28, 0.8), Vector2(0.31, 0.82), Vector2(0.31, 0.87), Vector2(0.18, 0.99)]), k.main(Shapes.STEEL), 12)
		k.add_solid_post(Vector3.ZERO, 0.28, 0.95)
		return
	k.usual(2.2, 1.25, 1.2)
	var s := k.size
	var paint := k.main(Color("4d6b52"))
	k.add_solid_box("metal", Vector3(0, s.y / 2.0 + 0.1, 0), s, paint, 0.06)
	for i in 5:
		k.add_box("metal", Vector3((i - 2) * s.x / 5.0, s.y / 2.0 + 0.1, 0), Vector3(0.09, s.y * 0.9, s.z + 0.1), paint.darkened(0.1), 0.02)
	k.add_box("metal", Vector3(0, s.y + 0.08, 0), Vector3(s.x + 0.12, 0.1, s.z + 0.12), paint.darkened(0.15), 0.03)
	if k.variant == 0:
		for side: float in [-1.0, 1.0]:
			k.add_box("metal", Vector3(side * s.x / 4.0, s.y + 0.2 if side < 0.0 else s.y + 0.55, 0.0 if side < 0.0 else -s.z / 2.0 - 0.05), Vector3(s.x / 2.0 - 0.04, 0.07, s.z + 0.06), Shapes.DARK.lightened(0.06), 0.03, Vector3(0.06 if side < 0.0 else -1.25, 0, 0))
	else:
		scrap(k)


## A heap of pipes, plates and wheels.
static func scrap(k: Shapes) -> void:
	var base := k.size.y + 0.15 if k.size.y > 0.0 else 0.1
	var wide := k.size.x if k.size.x > 0.0 else 2.0
	var deep := k.size.z if k.size.z > 0.0 else 1.5
	for i in 16:
		var place := Vector3(k.random.randf_range(-0.38, 0.38) * wide, base + k.random.randf() * 0.35, k.random.randf_range(-0.3, 0.3) * deep)
		var turn := Vector3(k.random.randf_range(-0.6, 0.6), k.random.randf() * TAU, k.random.randf_range(-0.6, 0.6))
		var paint: Color = [Shapes.RUST, Shapes.STEEL, Color("4f6d74"), Shapes.RUST.lightened(0.1), k.palette.accent][i % 5]
		if i % 3 == 0:
			k.add_box("metal", place, Vector3(0.9, 0.05, 0.55), paint, 0.01, turn)
		elif i % 3 == 1:
			k.add_box("metal", place, Vector3(1.2, 0.09, 0.09), paint, 0.02, turn)
		else:
			k.add_round("metal", Shapes.spot(place, turn), PackedVector2Array([Vector2(0.2, 0), Vector2(0.24, 0.05), Vector2(0.24, 0.13), Vector2(0.1, 0.17)]), paint, 10)
	if k.size.y <= 0.0:
		k.add_solid(Vector3(0, 0.2, 0), Vector3(wide * 0.8, 0.45, deep * 0.7))


## A lamp on a tall post. Kinds: 0 straight, 1 leaning.
static func yard_lamp(k: Shapes) -> void:
	k.usual(1.4, 6.0)
	if k.variant == 1:
		k.at = k.at * Shapes.spot(Vector3.ZERO, Vector3(0.05, 0, 0.1))
	k.add_round("metal", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.18, 0), Vector2(0.18, 0.5), Vector2(0.09, 0.6), Vector2(0.06, k.size.y)]), k.main(Shapes.STEEL), 10)
	k.add_bar("metal", Vector3(0, k.size.y - 0.1, 0), Vector3(0, k.size.y + 0.15, k.size.x), 0.045, k.main(Shapes.STEEL), 8)
	k.add_box("metal", Vector3(0, k.size.y + 0.13, k.size.x), Vector3(0.3, 0.14, 0.75), k.palette.trim, 0.05)
	k.add_solid_post(Vector3.ZERO, 0.14, k.size.y)


## Painted lines for parking, along x. Width is the number of metres, with a line every 2.6 m.
static func parking_lines(k: Shapes) -> void:
	k.usual(10.4, 0.0, 4.6)
	var paint := k.main(Color("c9c3ae"))
	for i in int(k.size.x / 2.6) + 1:
		var x := -k.size.x / 2.0 + i * 2.6
		for part in 4:
			if k.random.randf() < 0.18:
				continue
			k.add_box("concrete", Vector3(x, 0.0, -k.size.z / 2.0 + (part + 0.5) * k.size.z / 4.0), Vector3(0.12, 0.02, k.size.z / 4.0), paint.darkened(k.random.randf() * 0.15), 0.0)


## Kinds: 0 oil, 1 mud.
static func stain(k: Shapes) -> void:
	k.usual(1.6, 0.0, 1.1)
	k.details(true)
	k.add_stain("metal", Vector3.ZERO, Vector2(k.size.x, k.size.z) / 2.0, Color("35332f") if k.variant == 0 else Color("6b5a43"))
	k.details(false)


## Bags of sand in a low wall.
static func sandbags(k: Shapes) -> void:
	k.usual(2.4, 0.9)
	var rows := maxi(roundi(k.size.y / 0.2), 1)
	var colour := k.main(Color("9c8c68"))
	for row in rows:
		var count := int(k.size.x / 0.55) - (row % 2)
		for i in count:
			k.add_box("concrete", Vector3((i - (count - 1) / 2.0) * 0.55, 0.1 + row * 0.19, k.random.randf_range(-0.03, 0.03)), Vector3(0.56, 0.21, 0.36), colour.darkened(k.random.randf() * 0.12), 0.08, Vector3(0, k.random.randf_range(-0.08, 0.08), k.random.randf_range(-0.04, 0.04)))
	k.add_solid(Vector3(0, k.size.y / 2.0, 0), Vector3(k.size.x, k.size.y, 0.36))


## A post against cars. Kinds: 0 straight, 1 knocked over a little.
static func bollard(k: Shapes) -> void:
	k.usual(0.2, 1.0)
	if k.variant == 1:
		k.at = k.at * Shapes.spot(Vector3.ZERO, Vector3(0.35, 0, 0.1))
	var r := k.size.x / 2.0
	k.add_round("metal", Transform3D.IDENTITY, PackedVector2Array([Vector2(r, -0.2), Vector2(r, k.size.y - 0.06), Vector2(r * 0.6, k.size.y)]), k.main(Color("c08a3e")), 10)
	k.add_round("metal", Transform3D.IDENTITY, PackedVector2Array([Vector2(r + 0.008, k.size.y * 0.62), Vector2(r + 0.008, k.size.y * 0.8)]), k.palette.trim, 10)
	k.add_solid_post(Vector3.ZERO, r, k.size.y)


## Air and water for tyres, on a post with a coiled hose.
static func air_pump(k: Shapes) -> void:
	k.usual(0.5, 1.5, 0.36)
	k.add_solid_box("metal", Vector3(0, k.size.y / 2.0, 0), k.size, k.main(k.palette.trim), 0.07)
	k.add_text("metal", Shapes.spot(Vector3(0, k.size.y * 0.72, k.size.z / 2.0 - 0.02)), "AIR", 0.17, k.palette.accent, 0.04)
	k.add_round("metal", Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, k.size.y + 0.22, -0.05)), PackedVector2Array([Vector2(0.21, 0), Vector2(0.21, 0.1)]), k.palette.accent, 14)
	k.add_round("metal", Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, k.size.y + 0.22, 0.045)), PackedVector2Array([Vector2(0.17, 0), Vector2(0.17, 0.02)]), k.palette.trim, 14)
	var coil := PackedVector3Array()
	for i in 21:
		coil.append(Vector3(cos(i * 0.9) * 0.17, k.size.y * 0.4 + sin(i * 0.9) * 0.17, k.size.z / 2.0 + 0.03 + i * 0.004))
	k.details(true)
	k.add_line("metal", coil, 0.016, Shapes.TYRE, 5)
	k.details(false)


## A cart from the shop. Kinds: 0 standing, 1 on its side.
static func cart(k: Shapes) -> void:
	k.usual(0.55, 1.0, 0.95)
	if k.variant == 1:
		k.at = k.at * Shapes.spot(Vector3(0, 0.28, 0), Vector3(0, 0.4, PI / 2.0))
	var steel := Shapes.STEEL.lightened(0.15)
	var s := k.size
	for x: float in [-0.5, 0.5]:
		for y: float in [0.45, 0.62, 0.8]:
			k.add_bar("metal", Vector3(x * s.x, y, -0.42), Vector3(x * s.x, y, 0.42), 0.012, steel, 4)
		for z in 5:
			k.add_bar("metal", Vector3(x * s.x, 0.45, -0.42 + z * 0.21), Vector3(x * s.x, 0.82, -0.42 + z * 0.21), 0.01, steel, 3)
		k.add_bar("metal", Vector3(x * s.x, 0.14, -0.42), Vector3(x * s.x, 0.14, 0.42), 0.018, steel, 5)
		k.add_bar("metal", Vector3(x * s.x, 0.14, -0.42), Vector3(x * s.x, 1.0, -0.5), 0.018, steel, 5)
		for z: float in [-0.38, 0.38]:
			k.add_round("metal", Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x * s.x + 0.02, 0.065, z)), PackedVector2Array([Vector2(0.06, 0), Vector2(0.06, 0.04)]), Shapes.DARK, 8)
	for i in 4:
		k.add_bar("metal", Vector3((i / 3.0 - 0.5) * s.x, 0.45, -0.42), Vector3((i / 3.0 - 0.5) * s.x, 0.45, 0.42), 0.01, steel, 3)
		for z: float in [-0.42, 0.42]:
			k.add_bar("metal", Vector3((i / 3.0 - 0.5) * s.x, 0.45, z), Vector3((i / 3.0 - 0.5) * s.x, 0.82, z), 0.01, steel, 3)
	k.add_bar("metal", Vector3(-s.x / 2.0, 1.0, -0.5), Vector3(s.x / 2.0, 1.0, -0.5), 0.025, k.main(k.palette.accent), 6)
	k.add_solid(Vector3(0, 0.45, 0), Vector3(s.x, 0.8, 0.85))


## Wire fence between posts. Kinds: 0 whole, 1 pushed over in the middle.
static func wire_fence(k: Shapes) -> void:
	k.usual(4.0, 2.0)
	var steel := k.main(Shapes.STEEL)
	if k.variant == 1:
		k.at = k.at * Shapes.spot(Vector3.ZERO, Vector3(0.5, 0, 0))
	for i in 3:
		k.add_bar("metal", Vector3((i - 1) * k.size.x / 2.0, -0.2, 0), Vector3((i - 1) * k.size.x / 2.0, k.size.y + 0.1, 0), 0.04, steel, 7)
	for y: float in [0.1, k.size.y]:
		k.add_bar("metal", Vector3(-k.size.x / 2.0, y, 0), Vector3(k.size.x / 2.0, y, 0), 0.025, steel, 5)
	k.details(true)
	var step := 0.28
	var count := int((k.size.x + k.size.y) / step)
	for i in count:
		for side: float in [-1.0, 1.0]:
			# Wires lean both ways and end at the frame.
			var from := -k.size.x / 2.0 + i * step - k.size.y
			var a := Vector2(from, 0.1)
			var b := Vector2(from + k.size.y - 0.1, k.size.y)
			if a.x < -k.size.x / 2.0:
				a = Vector2(-k.size.x / 2.0, 0.1 - k.size.x / 2.0 - from)
			if b.x > k.size.x / 2.0:
				b = Vector2(k.size.x / 2.0, 0.1 + k.size.x / 2.0 - from)
			if b.y - a.y > 0.1:
				k.add_bar("metal", Vector3(a.x * side, a.y, 0), Vector3(b.x * side, b.y, 0), 0.007, steel, 3)
	k.details(false)
	k.add_solid(Vector3(0, k.size.y / 2.0, 0), Vector3(k.size.x, k.size.y, 0.06))


## A charger for electric vehicles, long without power. Kinds: 0 whole, 1 its cable lies on the ground.
static func charger(k: Shapes) -> void:
	k.usual(0.6, 1.9, 0.4)
	var s := k.size
	k.add_box("concrete", Vector3(0, 0.02, 0), Vector3(s.x + 0.3, 0.2, s.z + 0.3), Shapes.CONCRETE, 0.04)
	k.add_solid_box("metal", Vector3(0, s.y / 2.0, 0), s, k.palette.trim.lightened(0.12), 0.1)
	k.add_box("metal", Vector3(0, s.y * 0.9, 0), Vector3(s.x + 0.02, s.y * 0.1, s.z + 0.02), k.main(k.palette.second), 0.03)
	k.add_box("metal", Vector3(0, s.y * 0.7, s.z / 2.0), Vector3(s.x * 0.66, s.y * 0.17, 0.04), Shapes.DARK, 0.02)
	k.add_box("metal", Vector3(0, s.y * 0.2, s.z / 2.0 - 0.01), Vector3(s.x * 0.12, s.y * 0.3, 0.04), k.main(k.palette.second), 0.01)
	k.add_box("metal", Vector3(s.x / 2.0, s.y * 0.5, 0), Vector3(0.1, 0.2, 0.14), Shapes.DARK, 0.03)
	k.details(true)
	if k.variant == 1:
		k.add_line("metal", PackedVector3Array([Vector3(s.x * 0.5, s.y * 0.45, 0.1), Vector3(s.x * 0.8, 0.5, 0.25), Vector3(s.x, 0.04, 0.5), Vector3(s.x * 0.4, 0.04, 1.0), Vector3(-s.x * 0.5, 0.04, 0.9), Vector3(-s.x * 0.8, 0.04, 1.3)]), 0.028, Shapes.DARK, 6)
		k.add_box("metal", Vector3(-s.x * 0.85, 0.07, 1.4), Vector3(0.1, 0.1, 0.26), k.palette.second, 0.03, Vector3(0, 0.3, 0))
	else:
		k.add_line("metal", PackedVector3Array([Vector3(s.x * 0.3, s.y * 0.35, s.z / 2.0), Vector3(s.x * 0.5, 0.3, 0.3), Vector3(s.x * 0.85, 0.25, 0.2), Vector3(s.x * 0.85, 0.6, 0.05), Vector3(s.x * 0.62, s.y * 0.48, 0)]), 0.028, Shapes.DARK, 6)
	k.details(false)


## A steel box from a ship. Kinds: 0 shut, 1 its doors are open and you can walk in.
static func shipping_container(k: Shapes) -> void:
	k.usual(2.44, 2.6, 6.0)
	var s := k.size
	var paint := k.main(k.palette.accent)
	for side: float in [-1.0, 1.0]:
		k.add_solid_box("metal", Vector3(side * (s.x / 2.0 - 0.05), s.y / 2.0, 0), Vector3(0.06, s.y, s.z), paint.darkened(0.08), 0.0)
		for i in int(s.z / 0.4):
			k.add_box("metal", Vector3(side * (s.x / 2.0 - 0.03), s.y / 2.0, -s.z / 2.0 + (i + 0.5) * 0.4), Vector3(0.1, s.y - 0.3, 0.2), paint, 0.03)
		for z: float in [-1.0, 1.0]:
			k.add_box("metal", Vector3(side * (s.x / 2.0 - 0.06), s.y / 2.0, z * (s.z / 2.0 - 0.06)), Vector3(0.18, s.y, 0.18), paint.darkened(0.15), 0.02)
		for y: float in [0.08, s.y - 0.08]:
			k.add_box("metal", Vector3(side * (s.x / 2.0 - 0.05), y, 0), Vector3(0.16, 0.16, s.z), paint.darkened(0.15), 0.02)
	k.add_solid_box("metal", Vector3(0, s.y - 0.06, 0), Vector3(s.x - 0.1, 0.08, s.z - 0.1), paint.darkened(0.05), 0.0)
	k.add_solid_box("wood", Vector3(0, 0.07, 0), Vector3(s.x - 0.1, 0.12, s.z - 0.1), Shapes.WOOD.darkened(0.2), 0.0)
	k.add_solid_box("metal", Vector3(0, s.y / 2.0, -s.z / 2.0 + 0.05), Vector3(s.x - 0.1, s.y, 0.06), paint.darkened(0.08), 0.0)
	var half := s.x / 2.0
	for side: float in [-1.0, 1.0]:
		var before := k.at
		k.at = k.at * Shapes.spot(Vector3(side * (half - 0.04), 0, s.z / 2.0 + 0.02), Vector3(0, side * (2.0 if side > 0.0 else 1.5) if k.variant == 1 else 0.0, 0))
		k.add_solid_box("metal", Vector3(-side * half / 2.0, s.y / 2.0, 0), Vector3(half - 0.07, s.y - 0.1, 0.07), paint, 0.02)
		for bar: float in [0.35, 0.7]:
			k.add_bar("metal", Vector3(-side * half * bar, 0.1, 0.07), Vector3(-side * half * bar, s.y - 0.1, 0.07), 0.025, k.palette.trim, 6)
		k.at = before


## A wooden pallet. Kinds: 0 one, 1 a stack, 2 with boxes on it.
static func pallet(k: Shapes) -> void:
	k.usual(1.2, 0.14, 1.0)
	var count: int = [1, 6, 1][mini(k.variant, 2)]
	for p in count:
		var base := p * 0.145
		var turn := Vector3(0, k.random.randf_range(-0.06, 0.06), 0)
		for i in 5:
			k.add_box("wood", Vector3(0, base + 0.12, (i - 2) * k.size.z * 0.21), Vector3(k.size.x, 0.025, 0.13), Shapes.WOOD.lightened(k.random.randf() * 0.1), 0.0, turn)
		for i in 3:
			k.add_box("wood", Vector3((i - 1) * k.size.x * 0.44, base + 0.06, 0), Vector3(0.1, 0.1, k.size.z), Shapes.WOOD.darkened(0.1), 0.0, turn)
	if k.variant == 2:
		for i in 5:
			k.add_box("wood", Vector3((i % 2 - 0.5) * 0.55, 0.36 + (i / 4) * 0.42, ((i / 2) % 2 - 0.5) * 0.48), Vector3(0.5, 0.42, 0.44), Color("a3825a").lightened(k.random.randf() * 0.08), 0.02, Vector3(0, k.random.randf_range(-0.12, 0.12), 0))
	k.add_solid(Vector3(0, [0.07, 0.43, 0.35][mini(k.variant, 2)], 0), Vector3(k.size.x, [0.14, 0.87, 0.7][mini(k.variant, 2)], k.size.z))


## Where the carts of a shop stand, under a small roof.
static func cart_shelter(k: Shapes) -> void:
	k.usual(2.2, 2.3, 4.5)
	var s := k.size
	for x: float in [-0.5, 0.5]:
		for z in 3:
			k.add_bar("metal", Vector3(x * s.x, 0, (z - 1) * s.z * 0.46), Vector3(x * s.x, s.y + (0.3 if x < 0.0 else 0.0), (z - 1) * s.z * 0.46), 0.05, k.palette.second, 8)
		k.add_bar("metal", Vector3(x * s.x, 0.85, -s.z * 0.46), Vector3(x * s.x, 0.85, s.z * 0.46), 0.04, k.palette.second, 6)
		k.add_solid(Vector3(x * s.x, 0.5, 0), Vector3(0.1, 1.0, s.z))
	k.add_solid_box("metal", Vector3(0, s.y + 0.17, 0), Vector3(s.x + 0.5, 0.1, s.z + 0.3), k.main(k.palette.accent), 0.03, Vector3(0, 0, -0.13))


## Sharpened poles tied together, to keep others out.
static func spikes(k: Shapes) -> void:
	k.usual(3.0, 1.3)
	var count := int(k.size.x / 0.42)
	for i in count:
		var x := -k.size.x / 2.0 + (i + 0.5) * k.size.x / count
		var way := 1.0 if i % 2 else -1.0
		var long := k.size.y * k.random.randf_range(0.9, 1.15)
		var top := Vector3(x + k.random.randf_range(-0.1, 0.1), long, way * 0.62)
		var foot := Vector3(x, 0, -way * 0.5)
		k.add_bar("wood", foot, top, 0.055, Shapes.WOOD.lightened(k.random.randf() * 0.08), 7)
		k.add_bar("wood", top, top + (top - foot).normalized() * 0.25, 0.055, Shapes.WOOD.lightened(0.2), 7, 0.005)
	k.add_bar("wood", Vector3(-k.size.x / 2.0, k.size.y * 0.47, 0.03), Vector3(k.size.x / 2.0, k.size.y * 0.47, -0.03), 0.07, Shapes.WOOD.darkened(0.1), 7)
	k.add_solid(Vector3(0, k.size.y / 2.0, 0), Vector3(k.size.x, k.size.y, 0.6))


## A flagpole. Kinds: 0 with what is left of a flag, 1 bare.
static func flagpole(k: Shapes) -> void:
	k.usual(1.8, 8.0)
	k.add_box("concrete", Vector3(0, 0.1, 0), Vector3(0.7, 0.5, 0.7), Shapes.CONCRETE, 0.06)
	k.add_bar("metal", Vector3.ZERO, Vector3(0, k.size.y, 0), 0.06, k.palette.trim, 10, 0.035)
	k.add_solid_post(Vector3.ZERO, 0.1, k.size.y)
	if k.variant == 0:
		var paint := k.main(k.palette.accent)
		for i in 6:
			var long := k.size.x / 6.0
			var ragged := k.random.randf_range(0.0, 0.1) * i
			k.add_box("wood", Vector3((i + 0.5) * long + 0.04, k.size.y - 0.65 - i * 0.05, sin(i * 1.1) * 0.08), Vector3(long + 0.02, 1.1 - ragged, 0.03), paint if i % 3 else k.palette.trim, 0.0, Vector3(0, cos(i * 1.1) * 0.3, 0))


## A road cone. Kinds: 0 standing, 1 knocked over.
static func cone(k: Shapes) -> void:
	k.usual(0.4, 0.7)
	var place := Transform3D.IDENTITY if k.variant == 0 else Shapes.spot(Vector3(0, 0.17, 0), Vector3(0, 0.5, 1.4))
	k.add_round("metal", place, PackedVector2Array([Vector2(0.17, 0.03), Vector2(0.11, 0.3)]), k.main(k.palette.accent), 10)
	k.add_round("metal", place, PackedVector2Array([Vector2(0.11, 0.3), Vector2(0.075, 0.48)]), k.palette.trim, 10)
	k.add_round("metal", place, PackedVector2Array([Vector2(0.075, 0.48), Vector2(0.03, k.size.y)]), k.main(k.palette.accent), 10)
	k.add_round("metal", place, PackedVector2Array([Vector2(0.27, 0), Vector2(0.25, 0.04)]), Shapes.DARK, 4)


## A concrete tub where plants once were, and are again.
static func planter(k: Shapes) -> void:
	k.usual(2.4, 0.55, 0.9)
	var s := k.size
	k.add_solid_box("concrete", Vector3(0, s.y / 2.0, 0), s, k.main(Shapes.CONCRETE.lightened(0.08)), 0.07)
	k.add_box("stone", Vector3(0, s.y, 0), Vector3(s.x - 0.25, 0.04, s.z - 0.25), Color("574a38"), 0.0)
	for i in int(s.x * 4.0):
		k.add_tuft([Vector2i(2, 2), Vector2i(0, 3), Vector2i(1, 1), Vector2i(0, 2)][i % 4], Vector3(k.random.randf_range(-0.42, 0.42) * s.x, s.y, k.random.randf_range(-0.25, 0.25) * s.z), k.random.randf_range(0.5, 1.0), k.random.randf_range(0.8, 1.05))
