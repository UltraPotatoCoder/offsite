extends RefCounted
## What stands on a flat roof, and what somebody needs who lives up there.

const Shapes := preload("res://modules/places/kit/shapes.gd")


static func air_conditioner(k: Shapes) -> void:
	k.usual(1.5, 1.0, 1.1)
	var s := k.size
	k.add_solid_box("metal", Vector3(0, s.y / 2.0 + 0.12, 0), s, k.main(Shapes.STEEL.lightened(0.15)), 0.06)
	for x: float in [-0.4, 0.4]:
		k.add_box("metal", Vector3(x * s.x, 0.06, 0), Vector3(0.12, 0.14, s.z), Shapes.DARK, 0.0)
	k.add_round("metal", Shapes.spot(Vector3(0, s.y + 0.1, 0)), PackedVector2Array([Vector2(0.42, 0), Vector2(0.42, 0.1), Vector2(0.36, 0.1), Vector2(0.36, 0.04)]), Shapes.DARK, 14)
	k.details(true)
	for i in 6:
		k.add_box("metal", Vector3(0, 0.3 + i * 0.13, s.z / 2.0), Vector3(s.x * 0.8, 0.05, 0.05), Shapes.DARK.lightened(0.1), 0.0, Vector3(0.4, 0, 0))
	for i in 4:
		k.add_box("metal", Vector3(0, s.y + 0.21, 0), Vector3(0.8, 0.02, 0.04), Shapes.STEEL, 0.0, Vector3(0, i * PI / 4.0, 0))
	k.details(false)


## A pipe or a shaft. Kinds: 0 a shaft with a bend, 1 a thin pipe with a cap.
static func vent(k: Shapes) -> void:
	k.usual(0.5, 1.1)
	if k.variant == 1:
		k.add_round("metal", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.1, 0), Vector2(0.1, k.size.y), Vector2(0.2, k.size.y), Vector2(0.04, k.size.y + 0.16)]), Shapes.RUST.lightened(0.08), 10)
		return
	var w := k.size.x
	k.add_solid_box("metal", Vector3(0, k.size.y / 2.0, 0), Vector3(w, k.size.y, w), Shapes.STEEL, 0.04)
	k.add_box("metal", Vector3(0, k.size.y, w * 0.35), Vector3(w * 1.02, w, w * 1.7), Shapes.STEEL.lightened(0.05), 0.05)
	k.add_box("metal", Vector3(0, k.size.y, w * 1.2), Vector3(w * 0.84, w * 0.8, 0.04), Shapes.DARK, 0.0)


## A water tank on legs.
static func water_tank(k: Shapes) -> void:
	k.usual(2.0, 3.0)
	var r := k.size.x / 2.0
	var legs := k.size.y * 0.35
	var colour := k.main(Shapes.STEEL.lerp(k.palette.trim, 0.3))
	for i in 4:
		var a := PI / 4.0 + i * PI / 2.0
		var b := a + PI / 2.0
		k.add_box("metal", Vector3(cos(a) * r * 0.85, legs / 2.0, sin(a) * r * 0.85), Vector3(0.12, legs, 0.12), Shapes.RUST, 0.02)
		k.add_bar("metal", Vector3(cos(a) * r * 0.85, 0.05, sin(a) * r * 0.85), Vector3(cos(b) * r * 0.85, legs, sin(b) * r * 0.85), 0.03, Shapes.RUST, 4)
	var profile := PackedVector2Array([Vector2(r, legs)])
	for i in 3:
		var y := legs + (i + 1) * (k.size.y - legs) / 4.0
		profile.append_array(PackedVector2Array([Vector2(r, y - 0.05), Vector2(r + 0.05, y - 0.04), Vector2(r + 0.05, y + 0.04), Vector2(r, y + 0.05)]))
	profile.append_array(PackedVector2Array([Vector2(r, k.size.y - 0.1), Vector2(r + 0.08, k.size.y), Vector2(0.15, k.size.y + r * 0.35)]))
	k.add_round("metal", Transform3D.IDENTITY, profile, colour, 18)
	k.add_solid_post(Vector3.ZERO, r, k.size.y)
	k.add_line("metal", PackedVector3Array([Vector3(r + 0.1, k.size.y * 0.5, 0), Vector3(r + 0.1, 0.1, 0)]), 0.05, Shapes.RUST, 8)


## A mast for radio. Kinds: 0 a lattice with a dish, 1 a thin stick with crossbars.
static func antenna(k: Shapes) -> void:
	k.usual(0.7, 6.0)
	var high := k.size.y
	if k.variant == 1:
		k.add_bar("metal", Vector3.ZERO, Vector3(0.1, high, 0), 0.035, Shapes.STEEL, 6, 0.02)
		for i in 4:
			var y := high * (0.68 + i * 0.09)
			k.add_bar("metal", Vector3(-0.5 + i * 0.07, y, 0), Vector3(0.65 - i * 0.07, y + 0.05, 0), 0.016, Shapes.STEEL, 4)
		return
	var w := k.size.x
	var corners: Array[Vector3] = [Vector3(0, 0, w * 0.58), Vector3(-w / 2.0, 0, -w * 0.29), Vector3(w / 2.0, 0, -w * 0.29)]
	var steps := int(high / 0.8)
	for i in 3:
		var a := corners[i]
		var b := corners[(i + 1) % 3]
		k.add_bar("metal", a, a * 0.5 + Vector3.UP * high, 0.045, k.main(k.palette.accent), 6)
		for s in steps:
			var t := float(s) / steps
			var n := float(s + 1) / steps
			k.add_bar("metal", a * (1.0 - t * 0.5) + Vector3.UP * t * high, b * (1.0 - n * 0.5) + Vector3.UP * n * high, 0.022, Shapes.STEEL, 4)
	k.add_solid(Vector3(0, high / 2.0, 0), Vector3(w * 0.8, high, w * 0.8))
	k.add_bar("metal", Vector3(0, high, 0), Vector3(0, high + 2.0, 0), 0.025, Shapes.STEEL, 5)
	k.add_round("metal", Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0, high * 0.72, 0.35)), PackedVector2Array([Vector2(0.06, 0), Vector2(0.38, 0.1), Vector2(0.6, 0.3), Vector2(0.56, 0.31), Vector2(0.34, 0.15), Vector2(0.02, 0.06)]), k.palette.trim, 16)


## Solar panels on a frame, tilted to the south (+z).
static func solar_panel(k: Shapes) -> void:
	k.usual(2.2, 1.0, 1.4)
	var s := k.size
	var tilt := Vector3(0.5, 0, 0)
	k.add_box("metal", Vector3(0, s.y * 0.62, 0), Vector3(s.x, 0.06, s.z), Shapes.STEEL.lightened(0.2), 0.015, tilt)
	var basis := Basis.from_euler(tilt)
	for x in 4:
		for z in 2:
			k.add_box("metal", Vector3(0, s.y * 0.62, 0) + basis * Vector3((x - 1.5) * s.x * 0.24, 0.032, (z - 0.5) * s.z * 0.47), Vector3(s.x * 0.22, 0.03, s.z * 0.44), Color("2c3f58").lightened(0.04 * ((x + z) % 2)), 0.0, tilt)
	for x: float in [-0.42, 0.42]:
		k.add_bar("metal", Vector3(x * s.x, 0, -s.z * 0.38), Vector3(x * s.x, s.y * 0.95, -s.z * 0.38), 0.035, Shapes.STEEL, 5)
		k.add_bar("metal", Vector3(x * s.x, 0, s.z * 0.36), Vector3(x * s.x, s.y * 0.35, s.z * 0.36), 0.035, Shapes.STEEL, 5)
	k.add_solid(Vector3(0, s.y / 2.0, 0), Vector3(s.x, s.y, s.z * 0.8))


## A tarp on poles, to sit under. Kinds: 0 whole, 1 one pole has given way.
static func tarp(k: Shapes) -> void:
	k.usual(4.0, 2.4, 3.2)
	var s := k.size
	var cloth := k.main(Color("7d7a5c"))
	var corner := func(x: int, z: int) -> Vector3:
		var fx := x / 6.0
		var fz := z / 6.0
		var high := lerpf(s.y, s.y * 0.8, fz)
		if k.variant == 1:
			high -= s.y * 0.55 * fx * fz
		high -= 0.42 * sin(fx * PI) * sin(fz * PI) + 0.1 * sin(fx * PI)
		return Vector3((fx - 0.5) * s.x, high, (fz - 0.5) * s.z)
	for x in 6:
		for z in 6:
			var a: Vector3 = corner.call(x, z)
			var b: Vector3 = corner.call(x + 1, z)
			var c: Vector3 = corner.call(x + 1, z + 1)
			var d: Vector3 = corner.call(x, z + 1)
			var shade := cloth.darkened(0.05 * ((x + z) % 2))
			k.quad("wood", k.at * a, k.at * b, k.at * c, k.at * d, shade)
			k.quad("wood", k.at * (d + Vector3.DOWN * 0.03), k.at * (c + Vector3.DOWN * 0.03), k.at * (b + Vector3.DOWN * 0.03), k.at * (a + Vector3.DOWN * 0.03), shade.darkened(0.25))
	for x: int in [0, 6]:
		for z: int in [0, 6]:
			var top: Vector3 = corner.call(x, z)
			k.add_bar("wood", Vector3(top.x * 1.03, 0, top.z * 1.03), top + Vector3.UP * 0.08, 0.05, Shapes.WOOD, 6)
			k.add_solid_post(Vector3(top.x, 0, top.z), 0.06, top.y)


## Kinds: 0 a folding chair, 1 a deck chair, 2 a crate to sit on.
static func seat(k: Shapes) -> void:
	k.usual(0.55)
	var w := k.size.x
	var cloth := k.main(Color("4f6d74"))
	if k.variant == 2:
		for i in 3:
			for side: float in [-1.0, 1.0]:
				k.add_box("wood", Vector3(0, 0.08 + i * 0.14, side * w * 0.42), Vector3(w, 0.11, 0.03), Shapes.WOOD, 0.01)
				k.add_box("wood", Vector3(side * w * 0.45, 0.08 + i * 0.14, 0), Vector3(0.03, 0.11, w * 0.84), Shapes.WOOD.darkened(0.08), 0.01)
			k.add_box("wood", Vector3(0, 0.43, (i - 1) * w * 0.29), Vector3(w, 0.03, w * 0.26), Shapes.WOOD.lightened(0.05), 0.01)
		k.add_solid(Vector3(0, 0.22, 0), Vector3(w, 0.44, w))
		return
	var back := 0.25 if k.variant == 0 else 0.75
	k.add_box("wood", Vector3(0, 0.42, 0.02), Vector3(w * 0.9, 0.04, 0.5 if k.variant == 0 else 0.75), cloth, 0.015, Vector3(0.12, 0, 0))
	k.add_box("wood", Vector3(0, 0.68, -0.28 - back * 0.25), Vector3(w * 0.9, 0.6, 0.04), cloth.darkened(0.06), 0.015, Vector3(-back, 0, 0))
	for side: float in [-1.0, 1.0]:
		var x := side * w * 0.48
		k.add_bar("metal", Vector3(x, 0, 0.3), Vector3(x, 0.95, -0.32 - back * 0.4), 0.02, Shapes.STEEL, 5)
		k.add_bar("metal", Vector3(x, 0, -0.35), Vector3(x, 0.46, 0.28), 0.02, Shapes.STEEL, 5)
		k.add_box("wood", Vector3(x, 0.64, 0.0), Vector3(0.06, 0.03, 0.45), Shapes.WOOD, 0.01)


## Little lamps on a wire. It goes along x and hangs at the height of the part.
static func lamp_string(k: Shapes) -> void:
	k.usual(5.0, 0.5)
	k.details(true)
	var points := k.add_cable(Vector3(-k.size.x / 2.0, 0, 0), Vector3(k.size.x / 2.0, 0, 0), k.size.y, 0.014)
	for i in range(1, points.size() - 1):
		k.add_round("metal", Shapes.spot(points[i] + Vector3.DOWN * 0.17), PackedVector2Array([Vector2(0.02, 0), Vector2(0.06, 0.05), Vector2(0.05, 0.11), Vector2(0.025, 0.16)]), Color("e9d9a0") if i % 3 else Shapes.DARK, 8)
	k.details(false)


## A telescope for the lookout.
static func telescope(k: Shapes) -> void:
	k.usual(0.0, 1.3)
	var head := Vector3(0, k.size.y, 0)
	for i in 3:
		var a := i * TAU / 3.0
		k.add_bar("wood", Vector3(cos(a) * 0.42, 0, sin(a) * 0.42), head, 0.025, Shapes.WOOD, 5)
	k.add_bar("metal", head + Vector3(0, 0.02, -0.35), head + Vector3(0, 0.16, 0.45), 0.055, k.main(Shapes.DARK), 10, 0.075)
	k.add_solid_post(Vector3.ZERO, 0.15, k.size.y)
