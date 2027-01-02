extends RefCounted
## Furniture and fittings. To make something that can be searched, use a scene from
## containers/ next to the building and not one of these.

const Shapes := preload("res://modules/places/kit/shapes.gd")


## A table with a bench on each side, across x. Kinds: 0 tidy, 1 the table has tipped over.
static func booth(k: Shapes) -> void:
	k.usual(2.2, 0.0, 1.2)
	var seat := k.main(k.palette.second)
	k.details(true)
	for side: float in [-1.0, 1.0]:
		var x := side * (k.size.x / 2.0 - 0.25)
		k.add_box("wood", Vector3(x, 0.2, 0), Vector3(0.5, 0.4, k.size.z), Shapes.DARK.lightened(0.1), 0.02)
		k.add_box("concrete", Vector3(x, 0.45, 0), Vector3(0.52, 0.14, k.size.z), seat, 0.04)
		for i in 3:
			k.add_box("concrete", Vector3(x + side * 0.2, 0.78, (i - 1) * k.size.z / 3.0), Vector3(0.14, 0.6, k.size.z / 3.0 - 0.02), seat.darkened(0.05), 0.045, Vector3(0, 0, side * -0.1))
		k.add_solid(Vector3(x + side * 0.1, 0.5, 0), Vector3(0.4, 1.0, k.size.z))
	if k.variant == 1:
		k.add_box("wood", Vector3(0, 0.38, 0.1), Vector3(0.07, 0.75, k.size.z * 0.9), k.palette.trim, 0.02, Vector3(0, 0.3, 0.3))
	else:
		k.add_box("wood", Vector3(0, 0.76, 0), Vector3(0.78, 0.06, k.size.z * 0.95), k.palette.trim, 0.02)
		k.add_round("metal", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.24, 0), Vector2(0.22, 0.04), Vector2(0.05, 0.07), Vector2(0.05, 0.74)]), Shapes.STEEL, 10)
		_cup(k, Vector3(0.15, 0.79, 0.2), Shapes.RUST)
		_cup(k, Vector3(-0.2, 0.79, -0.25), k.palette.trim.darkened(0.1))
		k.add_solid(Vector3(0, 0.4, 0), Vector3(0.7, 0.8, k.size.z * 0.9))
	k.details(false)


static func _cup(k: Shapes, place: Vector3, colour: Color) -> void:
	k.add_round("metal", Shapes.spot(place), PackedVector2Array([Vector2(0.035, 0), Vector2(0.045, 0.1), Vector2(0.036, 0.1), Vector2(0.03, 0.03)]), colour, 8)


## A long bar with stools in front (+z).
static func bar(k: Shapes) -> void:
	k.usual(5.0, 1.05, 0.65)
	var s := k.size
	k.details(true)
	k.add_solid_box("wood", Vector3(0, s.y / 2.0, 0), Vector3(s.x, s.y, s.z), k.palette.wall_low, 0.03)
	k.add_box("wood", Vector3(0, s.y, 0.06), Vector3(s.x + 0.12, 0.08, s.z + 0.2), k.palette.trim, 0.03)
	for i in 3:
		k.add_box("metal", Vector3(0, 0.25 + i * 0.26, s.z / 2.0), Vector3(s.x, 0.05, 0.05), Shapes.STEEL.lightened(0.2), 0.01)
	for i in int(s.x / 0.85):
		var x := -s.x / 2.0 + 0.45 + i * 0.85
		if k.random.randf() < 0.2:
			# This one lies on the floor.
			_stool(k, Shapes.spot(Vector3(x, 0.2, s.z / 2.0 + 0.9), Vector3(PI / 2.0, k.random.randf() * 2.0, 0)))
			continue
		_stool(k, Shapes.spot(Vector3(x, 0, s.z / 2.0 + 0.5)))
	_cup(k, Vector3(-s.x * 0.3, s.y + 0.04, 0.1), Shapes.RUST)
	_cup(k, Vector3(s.x * 0.12, s.y + 0.04, 0.0), k.palette.trim.darkened(0.1))
	k.add_box("metal", Vector3(s.x * 0.34, s.y + 0.2, 0), Vector3(0.42, 0.32, 0.4), Shapes.STEEL, 0.05)
	k.details(false)


static func _stool(k: Shapes, place: Transform3D) -> void:
	k.add_round("metal", place, PackedVector2Array([Vector2(0.2, 0), Vector2(0.18, 0.03), Vector2(0.035, 0.06), Vector2(0.035, 0.62)]), Shapes.STEEL.lightened(0.1), 10)
	k.add_round("concrete", place, PackedVector2Array([Vector2(0.17, 0.6), Vector2(0.2, 0.63), Vector2(0.2, 0.69), Vector2(0.16, 0.73)]), k.palette.second, 12)


## Kitchen along a wall: a stove, a sink and a hood.
static func kitchen(k: Shapes) -> void:
	k.usual(4.0, 0.9, 0.65)
	var s := k.size
	var steel := Shapes.STEEL.lightened(0.12)
	k.details(true)
	k.add_solid_box("metal", Vector3(0, s.y / 2.0, 0), s, steel, 0.03)
	k.add_box("metal", Vector3(0, s.y + 0.02, 0), Vector3(s.x + 0.04, 0.05, s.z + 0.06), steel.lightened(0.12), 0.015)
	for i in int(s.x / 0.8):
		k.add_box("metal", Vector3(-s.x / 2.0 + 0.42 + i * 0.8, s.y * 0.48, s.z / 2.0 + 0.01), Vector3(0.7, s.y * 0.7, 0.04), steel.darkened(0.1), 0.015)
		k.add_box("metal", Vector3(-s.x / 2.0 + 0.42 + i * 0.8, s.y * 0.78, s.z / 2.0 + 0.05), Vector3(0.45, 0.03, 0.03), Shapes.DARK, 0.0)
	for i in 4:
		k.add_round("metal", Shapes.spot(Vector3(-s.x * 0.3 + (i % 2) * 0.36, s.y + 0.04, -0.14 + (i / 2) * 0.3)), PackedVector2Array([Vector2(0.13, 0), Vector2(0.13, 0.03)]), Shapes.DARK, 12)
	k.add_round("metal", Shapes.spot(Vector3(-s.x * 0.3, s.y + 0.07, 0.16)), PackedVector2Array([Vector2(0.13, 0), Vector2(0.15, 0.16), Vector2(0.13, 0.16), Vector2(0.11, 0.03)]), k.palette.accent, 12)
	k.add_box("metal", Vector3(-s.x * 0.26, s.y + 1.3, -0.05), Vector3(1.3, 0.4, s.z), steel.darkened(0.1), 0.06)
	k.add_box("metal", Vector3(-s.x * 0.26, s.y + 1.75, -0.15), Vector3(0.45, 0.8, 0.35), steel.darkened(0.15), 0.03)
	k.details(false)


## Kinds: 0 a fridge that is shut, 1 an open one, 2 a wide one with glass doors, for a shop.
static func fridge(k: Shapes) -> void:
	if k.variant == 2:
		k.usual(2.4, 2.1, 0.75)
	else:
		k.usual(0.8, 1.85, 0.7)
	var s := k.size
	var colour := k.main(k.palette.trim.lightened(0.1))
	k.details(true)
	k.add_solid(Vector3(0, s.y / 2.0, 0), s)
	if k.variant == 0:
		k.add_box("metal", Vector3(0, s.y / 2.0, 0), s, colour, 0.07)
		k.add_box("metal", Vector3(0, s.y * 0.68, s.z / 2.0 + 0.01), Vector3(s.x, 0.02, 0.02), Shapes.DARK, 0.0)
		k.add_box("metal", Vector3(s.x * 0.36, s.y * 0.5, s.z / 2.0 + 0.04), Vector3(0.05, 0.4, 0.06), Shapes.STEEL, 0.015)
	else:
		for side: float in [-1.0, 1.0]:
			k.add_box("metal", Vector3(side * (s.x / 2.0 - 0.04), s.y / 2.0, 0), Vector3(0.08, s.y, s.z), colour, 0.02)
		k.add_box("metal", Vector3(0, s.y / 2.0, -s.z / 2.0 + 0.04), Vector3(s.x, s.y, 0.08), colour.darkened(0.3), 0.0)
		k.add_box("metal", Vector3(0, s.y - 0.1, 0), Vector3(s.x, 0.2, s.z), colour, 0.02)
		k.add_box("metal", Vector3(0, 0.1, 0), Vector3(s.x, 0.2, s.z), colour, 0.02)
		for row in 3:
			k.add_box("metal", Vector3(0, 0.55 + row * 0.45, -0.05), Vector3(s.x - 0.16, 0.03, s.z * 0.7), Shapes.STEEL, 0.0)
			for i in int(s.x / 0.2):
				if k.random.randf() < 0.3:
					k.add_round("metal", Shapes.spot(Vector3(-s.x / 2.0 + 0.16 + i * 0.2, 0.565 + row * 0.45, 0.1)), PackedVector2Array([Vector2(0.05, 0), Vector2(0.05, 0.16), Vector2(0.02, 0.22)]), [Color("7d9a52"), k.palette.accent, Color("c08a3e")][i % 3], 7)
		if k.variant == 1:
			k.add_box("metal", Vector3(-s.x / 2.0 - 0.18, s.y / 2.0, s.z / 2.0 + s.x * 0.42), Vector3(0.08, s.y, s.x), colour.darkened(0.06), 0.02, Vector3(0, -0.4, 0))
		else:
			for i in 4:
				k.add_box("metal", Vector3((i / 3.0 - 0.5) * (s.x - 0.08), s.y / 2.0, s.z / 2.0), Vector3(0.07, s.y - 0.3, 0.06), Shapes.DARK, 0.01)
	k.details(false)


## Empty shelves for a shop, used from both sides. Kinds: 0 standing, 1 leaning on the next one.
static func shop_shelf(k: Shapes) -> void:
	k.usual(3.0, 1.6, 0.9)
	var s := k.size
	if k.variant == 1:
		k.at = k.at * Shapes.spot(Vector3(0, 0, 0), Vector3(0.42, 0, 0))
	var steel := k.main(k.palette.trim.lerp(Shapes.STEEL, 0.3))
	k.details(true)
	k.add_box("metal", Vector3(0, s.y / 2.0, 0), Vector3(s.x, s.y, 0.05), steel.darkened(0.12), 0.0)
	for x: float in [-0.5, 0.5]:
		k.add_box("metal", Vector3(x * s.x, s.y / 2.0, 0), Vector3(0.06, s.y, 0.16), steel.darkened(0.2), 0.01)
	for row in 4:
		var deep := s.z if row == 0 else s.z * 0.8
		var y := 0.12 + row * (s.y - 0.2) / 3.4
		k.add_box("metal", Vector3(0, y, 0), Vector3(s.x, 0.05, deep), steel, 0.01)
		for side: float in [-1.0, 1.0]:
			k.add_box("metal", Vector3(0, y, side * deep / 2.0), Vector3(s.x, 0.08, 0.02), k.palette.accent, 0.0)
			for i in int(s.x / 0.3):
				if k.random.randf() > 0.22:
					continue
				var place := Vector3(-s.x / 2.0 + 0.2 + i * 0.3, y + 0.025, side * deep * 0.3)
				var paint: Color = [Color("c08a3e"), Color("5f7f86"), k.palette.accent, Color("7d9a52"), k.palette.trim][(i * 3 + row) % 5]
				if i % 2:
					k.add_round("metal", Shapes.spot(place), PackedVector2Array([Vector2(0.055, 0), Vector2(0.055, 0.15)]), paint, 9)
				else:
					k.add_box("concrete", place + Vector3.UP * 0.13, Vector3(0.17, 0.26, 0.09), paint, 0.01, Vector3(0, k.random.randf_range(-0.4, 0.4), 0))
	k.add_solid(Vector3(0, s.y / 2.0, 0), Vector3(s.x, s.y, s.z * 0.8))
	k.details(false)


## Where you pay, with a belt and a till.
static func checkout(k: Shapes) -> void:
	k.usual(0.9, 0.9, 2.4)
	var s := k.size
	k.details(true)
	k.add_solid_box("wood", Vector3(0, s.y / 2.0, 0), s, k.main(k.palette.trim.darkened(0.1)), 0.04)
	k.add_box("wood", Vector3(0, 0.3, 0), Vector3(s.x + 0.03, 0.22, s.z + 0.03), k.palette.accent, 0.02)
	k.add_box("metal", Vector3(0, s.y, s.z * 0.18), Vector3(s.x * 0.62, 0.05, s.z * 0.58), Shapes.DARK, 0.01)
	k.add_box("metal", Vector3(0.1, s.y + 0.14, -s.z * 0.32), Vector3(0.42, 0.24, 0.42), Shapes.DARK.lightened(0.12), 0.04)
	k.add_box("metal", Vector3(0.1, s.y + 0.38, -s.z * 0.36), Vector3(0.36, 0.26, 0.06), Shapes.DARK, 0.02, Vector3(0, 0.3, 0))
	k.add_bar("metal", Vector3(-0.35, s.y, s.z * 0.44), Vector3(-0.35, s.y + 1.3, s.z * 0.44), 0.025, Shapes.STEEL, 6)
	k.add_box("metal", Vector3(-0.35, s.y + 1.35, s.z * 0.44), Vector3(0.34, 0.3, 0.1), k.palette.accent, 0.03)
	k.details(false)


## Two posts that lift a car. The arms are at half height.
static func car_lift(k: Shapes) -> void:
	k.usual(3.2, 2.7)
	var s := k.size
	var paint := k.main(Color("c08a3e"))
	for side: float in [-1.0, 1.0]:
		k.add_solid_box("metal", Vector3(side * s.x / 2.0, s.y / 2.0, 0), Vector3(0.3, s.y, 0.36), paint, 0.04)
		k.add_box("metal", Vector3(side * s.x / 2.0, 0.04, 0), Vector3(0.7, 0.08, 0.9), Shapes.DARK, 0.02)
		k.add_box("metal", Vector3(side * (s.x / 2.0 - 0.18), 1.25, 0), Vector3(0.14, 0.5, 0.5), Shapes.DARK, 0.03)
		for z: float in [-1.0, 1.0]:
			k.add_box("metal", Vector3(side * (s.x / 2.0 - 0.6), 1.1, z * 0.5), Vector3(1.1, 0.1, 0.13), Shapes.STEEL, 0.02, Vector3(0, side * z * 0.8, 0))
	k.add_box("metal", Vector3(0, s.y, 0), Vector3(s.x + 0.3, 0.16, 0.3), paint.darkened(0.1), 0.03)


## Tools on a board on the wall. Hang it at the height of its lower edge.
static func tool_board(k: Shapes) -> void:
	k.usual(2.4, 1.1)
	var s := k.size
	k.details(true)
	k.add_box("wood", Vector3(0, s.y / 2.0, 0), Vector3(s.x, s.y, 0.05), Shapes.WOOD, 0.01)
	var count := int(s.x / 0.24)
	for i in count:
		var x := -s.x / 2.0 + (i + 0.6) * s.x / count
		var long := k.random.randf_range(0.28, 0.5)
		if k.random.randf() < 0.25:
			# Only its outline is left.
			k.add_box("wood", Vector3(x, s.y * 0.62, 0.028), Vector3(0.06, long, 0.006), Shapes.WOOD.darkened(0.3), 0.0)
			continue
		var turn := Vector3(0, 0, k.random.randf_range(-0.08, 0.08))
		k.add_box("metal", Vector3(x, s.y * 0.62, 0.05), Vector3(0.045, long, 0.025), Shapes.STEEL.lightened(0.1) if i % 2 else k.palette.accent, 0.008, turn)
		k.add_box("metal", Vector3(x, s.y * 0.62 + long / 2.0, 0.05), Vector3(0.13, 0.08, 0.035), Shapes.STEEL, 0.01, turn)
	for i in 5:
		k.add_box("metal", Vector3((i - 2) * s.x * 0.18, s.y * 0.12, 0.08), Vector3(0.3, 0.14, 0.14), [k.palette.accent, Color("4f6d74")][i % 2], 0.02)
	k.details(false)


## A tool chest on wheels.
static func tool_chest(k: Shapes) -> void:
	k.usual(0.95, 1.05, 0.5)
	var s := k.size
	var paint := k.main(k.palette.accent)
	k.details(true)
	k.add_solid_box("metal", Vector3(0, s.y / 2.0 + 0.08, 0), s, paint, 0.03)
	for i in 5:
		var out := 0.18 if i == 3 else 0.0
		k.add_box("metal", Vector3(0, 0.22 + i * 0.19, s.z / 2.0 + 0.01 + out / 2.0), Vector3(s.x * 0.9, 0.16, 0.03 + out), paint.lightened(0.06), 0.01)
		k.add_box("metal", Vector3(0, 0.25 + i * 0.19, s.z / 2.0 + 0.04 + out), Vector3(s.x * 0.5, 0.025, 0.03), Shapes.STEEL.lightened(0.2), 0.0)
	for x: float in [-0.4, 0.4]:
		k.add_round("metal", Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x * s.x + 0.02, 0.06, 0.15)), PackedVector2Array([Vector2(0.06, 0), Vector2(0.06, 0.05)]), Shapes.DARK, 8)
	k.details(false)


## A crane on legs with an engine on its hook.
static func engine_hoist(k: Shapes) -> void:
	k.usual(1.0, 1.9, 1.5)
	var paint := k.main(k.palette.accent)
	k.details(true)
	for side: float in [-1.0, 1.0]:
		k.add_bar("metal", Vector3(side * 0.12, 0.1, -0.5), Vector3(side * 0.45, 0.1, 0.8), 0.045, paint, 6)
	k.add_box("metal", Vector3(0, k.size.y / 2.0, -0.5), Vector3(0.13, k.size.y, 0.13), paint, 0.02)
	k.add_bar("metal", Vector3(0, k.size.y - 0.1, -0.5), Vector3(0, k.size.y + 0.15, 0.75), 0.06, paint, 6)
	k.add_bar("metal", Vector3(0, 0.7, -0.45), Vector3(0, k.size.y, 0.05), 0.045, Shapes.STEEL, 8)
	k.add_bar("metal", Vector3(0, k.size.y + 0.12, 0.68), Vector3(0, 1.15, 0.68), 0.015, Shapes.DARK, 4)
	k.add_box("metal", Vector3(0, 0.95, 0.68), Vector3(0.42, 0.34, 0.5), Shapes.STEEL.darkened(0.2), 0.05)
	k.add_box("metal", Vector3(0, 1.14, 0.68), Vector3(0.28, 0.12, 0.42), Shapes.RUST, 0.03)
	for i in 3:
		k.add_round("metal", Shapes.spot(Vector3(0.24, 0.85, 0.52 + i * 0.16), Vector3(0, 0, -1.0)), PackedVector2Array([Vector2(0.045, 0), Vector2(0.045, 0.22)]), Shapes.RUST.darkened(0.1), 7)
	k.add_solid(Vector3(0, 0.8, 0), Vector3(0.5, 1.6, 1.3))
	k.details(false)


## A lift for a motorcycle, with a flat table. Kinds: 0 low, 1 raised.
static func bike_lift(k: Shapes) -> void:
	k.usual(0.8, 0.75, 2.2)
	var s := k.size
	var high := 0.2 if k.variant == 0 else s.y
	k.add_solid_box("metal", Vector3(0, high, 0), Vector3(s.x, 0.09, s.z), k.main(k.palette.accent), 0.02)
	k.add_box("metal", Vector3(0, 0.04, 0), Vector3(s.x * 0.8, 0.08, s.z * 0.8), Shapes.DARK, 0.02)
	for side: float in [-1.0, 1.0]:
		for way: float in [-1.0, 1.0]:
			k.add_bar("metal", Vector3(side * s.x * 0.3, 0.08, way * s.z * 0.3), Vector3(side * s.x * 0.3, high - 0.04, -way * s.z * 0.3), 0.03, Shapes.STEEL, 5)
	k.add_box("metal", Vector3(0, high + 0.2, -s.z / 2.0 + 0.2), Vector3(0.3, 0.34, 0.1), Shapes.STEEL, 0.02)


## A desk with a chair behind it. Kinds: 0 tidy, 1 searched in a hurry.
static func desk(k: Shapes) -> void:
	k.usual(1.5, 0.75, 0.75)
	var s := k.size
	var wood := k.main(Shapes.WOOD)
	k.details(true)
	k.add_box("wood", Vector3(0, s.y, 0), Vector3(s.x, 0.06, s.z), wood, 0.02)
	for side: float in [-1.0, 1.0]:
		k.add_box("wood", Vector3(side * (s.x / 2.0 - 0.22), s.y / 2.0, 0), Vector3(0.4, s.y - 0.04, s.z - 0.1), wood.darkened(0.12), 0.02)
		for i in 3:
			var out := 0.22 if k.variant == 1 and i != 1 else 0.0
			k.add_box("wood", Vector3(side * (s.x / 2.0 - 0.22), 0.15 + i * 0.22, -s.z / 2.0 + 0.04 - out / 2.0), Vector3(0.34, 0.18, 0.04 + out), wood.darkened(0.04), 0.01)
	k.add_solid(Vector3(0, s.y / 2.0, 0), s)
	k.add_box("metal", Vector3(0.25, s.y + 0.26, 0.05), Vector3(0.55, 0.36, 0.05), Shapes.DARK, 0.02, Vector3(0, 0.25, 0.5 if k.variant == 1 else 0.0))
	for i in 5:
		k.add_box("concrete", Vector3(k.random.randf_range(-0.6, 0.2), s.y + 0.035 + i * 0.004, k.random.randf_range(-0.2, 0.25)), Vector3(0.21, 0.004, 0.29), Color("d8d2c0"), 0.0, Vector3(0, k.random.randf() * 2.0, 0))
	# The chair has fallen over in the messy kind.
	k.at = k.at * (Shapes.spot(Vector3(0.1, 0, -0.85), Vector3(0, 2.6, 0)) if k.variant == 0 else Shapes.spot(Vector3(0.1, 0.3, -0.85), Vector3(-PI / 2.0 + 0.1, 0.6, 0)))
	k.add_box("concrete", Vector3(0, 0.48, 0), Vector3(0.48, 0.09, 0.46), Shapes.DARK.lightened(0.1), 0.03)
	k.add_box("concrete", Vector3(0, 0.85, -0.24), Vector3(0.44, 0.55, 0.07), Shapes.DARK.lightened(0.08), 0.03)
	k.add_bar("metal", Vector3(0, 0.1, 0), Vector3(0, 0.46, 0), 0.035, Shapes.STEEL, 6)
	for i in 5:
		k.add_bar("metal", Vector3(0, 0.1, 0), Vector3(cos(i * TAU / 5.0) * 0.28, 0.05, sin(i * TAU / 5.0) * 0.28), 0.022, Shapes.STEEL, 5)
	k.details(false)


## Bars of a cell. Kinds: 0 bars only, 1 with its door open, 2 with its door shut.
static func cell_bars(k: Shapes) -> void:
	k.usual(3.0, 2.9)
	var s := k.size
	var steel := k.main(Shapes.DARK.lightened(0.14))
	var gap := Vector2(-0.5, 0.5) if k.variant > 0 else Vector2(9, 9)
	k.details(true)
	for y: float in [0.06, 1.2, s.y - 0.06]:
		if k.variant > 0 and y < s.y - 0.2:
			for side: float in [-1.0, 1.0]:
				k.add_box("metal", Vector3(side * (s.x / 4.0 + 0.25), y, 0), Vector3(s.x / 2.0 - 0.5, 0.07, 0.07), steel, 0.0)
		else:
			k.add_box("metal", Vector3(0, y, 0), Vector3(s.x, 0.07, 0.07), steel, 0.0)
	for i in int(s.x / 0.16) + 1:
		var x := -s.x / 2.0 + i * 0.16
		if x > gap.x + 0.03 and x < gap.y - 0.03:
			if s.y > 2.3:
				k.add_bar("metal", Vector3(x, 2.25, 0), Vector3(x, s.y, 0), 0.018, steel, 6)
			continue
		k.add_bar("metal", Vector3(x, 0, 0), Vector3(x, s.y, 0), 0.018, steel, 6)
	if k.variant > 0:
		k.add_box("metal", Vector3(0, 2.25, 0), Vector3(1.0, 0.07, 0.07), steel, 0.0)
		for side: float in [-1.0, 1.0]:
			k.add_solid(Vector3(side * (s.x / 4.0 + 0.25), s.y / 2.0, 0), Vector3(s.x / 2.0 - 0.5, s.y, 0.08))
			k.add_box("metal", Vector3(side * 0.5, 1.13, 0), Vector3(0.06, 2.26, 0.08), steel, 0.0)
		var before := k.at
		k.at = k.at * Shapes.spot(Vector3(-0.47, 0, 0.05), Vector3(0, -1.9 if k.variant == 1 else 0.0, 0))
		for i in 7:
			k.add_bar("metal", Vector3(i * 0.155, 0.05, 0), Vector3(i * 0.155, 2.2, 0), 0.018, steel, 6)
		for y: float in [0.06, 1.1, 2.2]:
			k.add_box("metal", Vector3(0.46, y, 0), Vector3(0.96, 0.07, 0.05), steel, 0.0)
		k.add_box("metal", Vector3(0.86, 1.1, 0), Vector3(0.16, 0.26, 0.1), Shapes.STEEL, 0.02)
		k.at = before
		if k.variant == 2:
			k.add_solid(Vector3(0, 1.13, 0.05), Vector3(1.0, 2.26, 0.08))
	else:
		k.add_solid(Vector3(0, s.y / 2.0, 0), Vector3(s.x, s.y, 0.08))
	k.details(false)


## A narrow bed fixed to the wall at its back (-z).
static func cot(k: Shapes) -> void:
	k.usual(1.9, 0.45, 0.75)
	k.details(true)
	k.add_solid_box("metal", Vector3(0, k.size.y, 0), Vector3(k.size.x, 0.07, k.size.z), Shapes.STEEL, 0.015)
	k.add_box("concrete", Vector3(0.05, k.size.y + 0.1, 0), Vector3(k.size.x - 0.15, 0.13, k.size.z - 0.1), k.main(Color("8a8f86")), 0.04)
	k.add_box("concrete", Vector3(-k.size.x / 2.0 + 0.28, k.size.y + 0.2, 0), Vector3(0.36, 0.1, 0.5), Color("d0c9b6"), 0.04)
	for side: float in [-1.0, 1.0]:
		k.add_bar("metal", Vector3(side * k.size.x * 0.42, 0, k.size.z * 0.4), Vector3(side * k.size.x * 0.42, k.size.y, k.size.z * 0.4), 0.025, Shapes.STEEL, 6)
	k.details(false)


## Lockers side by side, 0.45 m each. Kinds: 0 shut, 1 some are open.
static func lockers(k: Shapes) -> void:
	k.usual(1.8, 1.9, 0.5)
	var s := k.size
	var count := maxi(roundi(s.x / 0.45), 1)
	var paint := k.main(Color("566d78"))
	k.details(true)
	k.add_solid_box("metal", Vector3(0, s.y / 2.0, 0), s, paint.darkened(0.25), 0.02)
	for i in count:
		var x := -s.x / 2.0 + (i + 0.5) * s.x / count
		var is_open := k.variant == 1 and i % 3 == 1
		if is_open:
			k.add_box("metal", Vector3(x, s.y / 2.0, s.z / 2.0 + 0.005), Vector3(0.38, s.y - 0.12, 0.01), Shapes.DARK, 0.0)
			k.add_box("metal", Vector3(x - 0.24, s.y / 2.0, s.z / 2.0 + 0.2), Vector3(0.025, s.y - 0.1, 0.4), paint, 0.0, Vector3(0, -0.15, 0))
			continue
		k.add_box("metal", Vector3(x, s.y / 2.0, s.z / 2.0 + 0.012), Vector3(0.41, s.y - 0.08, 0.035), paint.lightened(0.04 * (i % 2)), 0.012)
		for v in 3:
			k.add_box("metal", Vector3(x, s.y * 0.82 + v * 0.06, s.z / 2.0 + 0.032), Vector3(0.22, 0.02, 0.01), Shapes.DARK, 0.0)
		k.add_box("metal", Vector3(x + 0.14, s.y * 0.52, s.z / 2.0 + 0.04), Vector3(0.035, 0.13, 0.03), Shapes.STEEL.lightened(0.2), 0.0)
	k.details(false)


## A picture or notice on a wall. Kinds: 0 a poster, 1 a board full of notes, 2 a map.
static func poster(k: Shapes) -> void:
	k.usual([0.7, 1.8, 1.4][mini(k.variant, 2)], [1.0, 1.1, 1.0][mini(k.variant, 2)])
	var s := k.size
	k.details(true)
	if k.variant == 1:
		k.add_box("wood", Vector3(0, s.y / 2.0, 0), Vector3(s.x, s.y, 0.05), Color("a3825a"), 0.02)
		for i in 9:
			k.add_box("concrete", Vector3(k.random.randf_range(-0.42, 0.42) * s.x, k.random.randf_range(0.18, 0.82) * s.y, 0.028 + i * 0.001), Vector3(0.22, 0.29, 0.006), [Color("ddd6c2"), Color("d5c07a"), Color("b7c6c4")][i % 3], 0.0, Vector3(0, 0, k.random.randf_range(-0.15, 0.15)))
	elif k.variant == 2:
		k.add_box("concrete", Vector3(0, s.y / 2.0, 0), Vector3(s.x, s.y, 0.03), Color("c9bf9c"), 0.0)
		for i in 6:
			var points := PackedVector3Array()
			var middle := Vector2(k.random.randf_range(-0.3, 0.3) * s.x, k.random.randf_range(0.25, 0.75) * s.y)
			for c in 7:
				var a := -TAU * c / 7.0
				points.append(Vector3(middle.x + cos(a) * k.random.randf_range(0.08, 0.2), middle.y + sin(a) * k.random.randf_range(0.06, 0.15), 0.017 + i * 0.0006))
			k.add_flat("concrete", points, [Color("93a170"), Color("7f9aa3"), Color("b09a6c")][i % 3])
		k.add_line("metal", PackedVector3Array([Vector3(-0.3 * s.x, 0.3 * s.y, 0.025), Vector3(-0.05 * s.x, 0.45 * s.y, 0.025), Vector3(0.3 * s.x, 0.72 * s.y, 0.025)]), 0.008, Color("a5402c"), 3)
	else:
		k.add_box("concrete", Vector3(0, s.y / 2.0, 0), Vector3(s.x, s.y, 0.02), k.main(Color("4f6d74")), 0.0, Vector3(0, 0, k.random.randf_range(-0.05, 0.05)))
		k.add_box("concrete", Vector3(0, s.y * 0.68, 0.006), Vector3(s.x * 0.8, s.y * 0.44, 0.02), Color("c9a25e"), 0.0)
		k.add_box("concrete", Vector3(0, s.y * 0.2, 0.006), Vector3(s.x * 0.7, s.y * 0.08, 0.02), Color("ddd6c2"), 0.0)
	k.details(false)


## Things that fell on the floor: paper, tins, glass and leaves.
static func litter(k: Shapes) -> void:
	k.usual(3.0, 0.0, 3.0)
	k.details(true)
	for i in int(k.size.x * k.size.z * 1.6):
		var place := Vector3(k.random.randf_range(-0.5, 0.5) * k.size.x, 0.03, k.random.randf_range(-0.5, 0.5) * k.size.z)
		match i % 5:
			0, 1:
				k.add_box("concrete", place, Vector3(0.21, 0.008, 0.28), Color("cfc8b5").darkened(k.random.randf() * 0.2), 0.0, Vector3(0, k.random.randf() * 3.0, 0))
			2:
				k.add_bar("metal", place + Vector3.UP * 0.03, place + Vector3(0.1, 0.03, 0.05), 0.045, [Shapes.RUST, Color("5f7f86")][i % 2], 8)
			3:
				k.add_box("wood", place, Vector3(0.5, 0.03, 0.08), Shapes.WOOD, 0.0, Vector3(0, k.random.randf() * 3.0, 0))
			_:
				k.add_box("concrete", place, Vector3(0.12, 0.05, 0.09), k.palette.inside.darkened(0.1), 0.01, Vector3(0, k.random.randf() * 3.0, 0))
	k.details(false)


## A lamp on the ceiling, hung at the height of the part. Kinds: 0 straight, 1 hanging by one wire.
static func ceiling_lamp(k: Shapes) -> void:
	k.usual(1.3, 0.3)
	k.details(true)
	var tilt := 0.5 if k.variant == 1 else 0.0
	for side: float in [-1.0, 1.0]:
		if side > 0.0 and k.variant == 1:
			continue
		k.add_bar("metal", Vector3(side * k.size.x * 0.4, 0, 0), Vector3(side * k.size.x * 0.4, -k.size.y, 0), 0.01, Shapes.DARK, 3)
	k.add_box("metal", Vector3(0, -k.size.y - (0.28 if k.variant == 1 else 0.0), 0), Vector3(k.size.x, 0.09, 0.26), k.palette.trim, 0.03, Vector3(0, 0, -tilt))
	k.details(false)


## A chest freezer with sliding lids. Kinds: 0 shut, 1 a lid is gone.
static func freezer(k: Shapes) -> void:
	k.usual(2.2, 0.9, 0.9)
	var s := k.size
	k.details(true)
	k.add_solid_box("metal", Vector3(0, s.y / 2.0, 0), s, k.main(k.palette.trim.lightened(0.14)), 0.07)
	k.add_box("metal", Vector3(0, s.y * 0.6, 0), Vector3(s.x + 0.02, 0.1, s.z + 0.02), k.palette.accent, 0.0)
	k.add_box("metal", Vector3(0, s.y + 0.01, 0), Vector3(s.x - 0.14, 0.03, s.z - 0.14), Shapes.DARK, 0.0)
	for side: float in [-1.0, 1.0]:
		if k.variant == 1 and side > 0.0:
			continue
		k.add_box("stone", Vector3(side * s.x * 0.23, s.y + 0.04, 0), Vector3(s.x * 0.46, 0.04, s.z - 0.1), Shapes.GLASS.lightened(0.15), 0.01)
		k.add_box("metal", Vector3(side * s.x * 0.03, s.y + 0.06, 0), Vector3(0.05, 0.05, s.z - 0.1), Shapes.STEEL, 0.0)
	k.details(false)


## Kinds: 0 a toilet, 1 a sink with a mirror, for against a wall at the back (-z).
static func bathroom(k: Shapes) -> void:
	k.usual(0.6)
	var white := k.main(Color("cfcabd"))
	k.details(true)
	if k.variant == 1:
		k.add_box("concrete", Vector3(0, 0.82, 0), Vector3(k.size.x, 0.18, 0.45), white, 0.05)
		k.add_box("concrete", Vector3(0, 0.37, -0.08), Vector3(0.18, 0.74, 0.18), white.darkened(0.05), 0.04)
		k.add_bar("metal", Vector3(0, 0.9, -0.16), Vector3(0, 1.08, -0.08), 0.02, Shapes.STEEL, 6)
		k.add_box("stone", Vector3(0, 1.5, -0.2), Vector3(k.size.x, 0.7, 0.03), Shapes.GLASS.lightened(0.25), 0.0)
		k.add_solid(Vector3(0, 0.45, 0), Vector3(k.size.x, 0.9, 0.45))
	else:
		k.add_round("concrete", Shapes.spot(Vector3(0, 0, 0.08)), PackedVector2Array([Vector2(0.14, 0), Vector2(0.13, 0.2), Vector2(0.22, 0.36), Vector2(0.22, 0.42), Vector2(0.15, 0.42), Vector2(0.1, 0.28)]), white, 12)
		k.add_box("concrete", Vector3(0, 0.62, -0.2), Vector3(0.42, 0.42, 0.18), white, 0.04)
		k.add_solid(Vector3(0, 0.4, 0), Vector3(0.44, 0.8, 0.6))
	k.details(false)


## A rack for long guns, for on a wall. Kinds: 0 empty but for one, 1 all gone.
static func gun_rack(k: Shapes) -> void:
	k.usual(1.8, 1.5)
	var s := k.size
	k.details(true)
	k.add_box("metal", Vector3(0, s.y / 2.0, 0), Vector3(s.x, s.y, 0.05), Shapes.DARK.lightened(0.08), 0.01)
	for y: float in [0.12, 0.72]:
		k.add_box("metal", Vector3(0, y * s.y, 0.1), Vector3(s.x, 0.08, 0.18), k.main(k.palette.accent), 0.01)
	for i in int(s.x / 0.24):
		var x := -s.x / 2.0 + 0.14 + i * 0.24
		k.add_box("metal", Vector3(x, s.y * 0.78, 0.15), Vector3(0.03, 0.1, 0.1), Shapes.STEEL, 0.0)
		if k.variant == 0 and i == 4:
			k.add_box("wood", Vector3(x + 0.12, 0.36, 0.13), Vector3(0.05, 0.4, 0.13), Shapes.WOOD.darkened(0.15), 0.02, Vector3(-0.1, 0, 0))
			k.add_bar("metal", Vector3(x + 0.12, 0.5, 0.12), Vector3(x + 0.12, 1.3, 0.12), 0.02, Shapes.DARK, 7)
	k.details(false)


## A heavy safe. Kinds: 0 shut, 1 open.
static func safe(k: Shapes) -> void:
	k.usual(0.8, 1.1, 0.7)
	var s := k.size
	var paint := k.main(Color("4f5a5c"))
	k.details(true)
	k.add_solid_box("metal", Vector3(0, s.y / 2.0, 0), s, paint, 0.06)
	k.add_box("metal", Vector3(0, s.y / 2.0, s.z / 2.0 + 0.005), Vector3(s.x * 0.8, s.y * 0.82, 0.02), Shapes.DARK, 0.0)
	var before := k.at
	k.at = k.at * Shapes.spot(Vector3(-s.x * 0.4, 0, s.z / 2.0 + 0.04), Vector3(0, -1.7 if k.variant == 1 else 0.0, 0))
	k.add_box("metal", Vector3(s.x * 0.4, s.y / 2.0, 0), Vector3(s.x * 0.8, s.y * 0.82, 0.09), paint.lightened(0.06), 0.03)
	k.add_round("metal", Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(s.x * 0.5, s.y * 0.55, 0.04)), PackedVector2Array([Vector2(0.09, 0), Vector2(0.09, 0.05)]), Shapes.STEEL.lightened(0.15), 12)
	k.add_box("metal", Vector3(s.x * 0.2, s.y * 0.55, 0.07), Vector3(0.04, 0.24, 0.04), Shapes.STEEL.lightened(0.15), 0.01)
	k.at = before
	k.details(false)
