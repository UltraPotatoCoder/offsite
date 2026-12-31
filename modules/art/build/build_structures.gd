extends SceneTree
## Makes the ruins: buildings, the fuel station, the water tower, the Ferris wheel, wrecks
## and street furniture. Each becomes one scene with a detailed model for close by, a
## simple one for far away, and solid shapes to bump into.
##
##   godot --path . --script res://modules/art/build/build_structures.gd

const Kit := preload("res://modules/art/mesh_kit.gd")
const FOLDER := "res://modules/art/structures/"
const BAY := 4.0 # width of one window bay in a building
const FLOOR := 3.6

const CONCRETE := Color("8d897d")
const DARK_CONCRETE := Color("74736b")
const INSIDE := Color("2b2c2d")
const RUST := Color("8a4630")
const RED := Color("a5402c")
const STEEL := Color("6d6f6c")
const CREAM := Color("d9ccae")
const TYRE := Color("2a2a29")
const GLASS := Color("2f3a3e")

## "near" is where the detailed model takes over, "far" is where even the simple one goes.
const LIST: Array[Dictionary] = [
	{ "name": "fuel_station", "near": 260.0, "far": 2500.0 },
	{ "name": "water_tower", "near": 260.0, "far": 5000.0 },
	{ "name": "ferris_wheel", "near": 500.0, "far": 9000.0 },
	{ "name": "viaduct_span", "near": 300.0, "far": 4000.0 },
	{ "name": "viaduct_broken", "near": 300.0, "far": 4000.0 },
	{ "name": "viaduct_pier", "near": 300.0, "far": 4000.0 },
	{ "name": "shop", "near": 220.0, "far": 2500.0 },
	{ "name": "flats", "near": 320.0, "far": 6000.0 },
	{ "name": "long_flats", "near": 320.0, "far": 6000.0 },
	{ "name": "office", "near": 350.0, "far": 9000.0 },
	{ "name": "tower", "near": 450.0, "far": 12000.0 },
	{ "name": "ruined_tower", "near": 450.0, "far": 12000.0 },
	{ "name": "spire", "near": 600.0, "far": 14000.0 },
	{ "name": "car", "near": 70.0, "far": 420.0 },
	{ "name": "van", "near": 70.0, "far": 420.0 },
	{ "name": "bus", "near": 110.0, "far": 900.0 },
	{ "name": "traffic_light", "near": 90.0, "far": 500.0 },
	{ "name": "lamp_post", "near": 80.0, "far": 500.0 },
	{ "name": "barrel", "near": 50.0, "far": 220.0 },
	{ "name": "banner", "near": 200.0, "far": 1500.0 },
	{ "name": "rock_wall", "near": 200.0, "far": 2500.0 },
	{ "name": "flat_rocks", "near": 90.0, "far": 500.0 },
]

var _materials: Dictionary[String, Material] = {}
## Solid shapes of the model being made: { "shape": Shape3D, "place": Transform3D }.
var _solids: Array[Dictionary] = []


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	_make_materials()
	for entry in LIST:
		_make(entry)
	quit()


func _make(entry: Dictionary) -> void:
	var name: String = entry["name"]
	var body := StaticBody3D.new()
	body.name = name.to_pascal_case()
	var report := "%-15s" % name
	for level in 2:
		_solids.clear()
		var kit := Kit.new(hash(name))
		kit.simple = level == 1
		call("_" + name, kit)
		var path := "%s%s_%d.res" % [FOLDER, name, level]
		var mesh := kit.build(_materials)
		mesh.resource_name = name
		ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		var model := MeshInstance3D.new()
		model.name = "Far" if level else "Near"
		model.mesh = load(path)
		model.visibility_range_begin = entry["near"] if level else 0.0
		model.visibility_range_end = entry["far"] if level else entry["near"]
		body.add_child(model)
		model.owner = body
		var count := 0
		for surface in mesh.get_surface_count():
			count += maxi(mesh.surface_get_array_index_len(surface), 0) / 3
		report += "  %6d triangles" % count
	for i in _solids.size():
		var solid := CollisionShape3D.new()
		solid.name = "Solid%d" % (i + 1)
		solid.shape = _solids[i]["shape"]
		solid.transform = _solids[i]["place"]
		body.add_child(solid)
		solid.owner = body
	var scene := PackedScene.new()
	scene.pack(body)
	ResourceSaver.save(scene, FOLDER + name + ".tscn")
	body.free()
	print(report, "  %d solids" % _solids.size())


func _make_materials() -> void:
	var looks: Dictionary[String, Dictionary] = {
		"concrete": {
			"brush_size": 7.0, "tone_strength": 0.42, "drip_strength": 0.42, "crack_strength": 0.55, "moss": 0.42,
			"drip_colour": Color("5a5043"),
		},
		"metal": {
			"brush_size": 3.5, "tone_strength": 0.40, "drip_strength": 0.75, "moss": 0.16, "roughness_value": 0.72,
			"drip_colour": Color("6e3820"),
		},
		"stone": {
			"brush_size": 8.0, "tone_strength": 0.5, "drip_strength": 0.12, "crack_strength": 0.3, "moss": 0.55,
		},
	}
	for look in looks:
		var material := ShaderMaterial.new()
		material.shader = load("res://modules/art/painted.gdshader")
		material.set_shader_parameter("brush", load("res://modules/art/brush.png"))
		for value: String in looks[look]:
			material.set_shader_parameter(value, looks[look][value])
		_materials[look] = material
	var ivy: ShaderMaterial = load("res://modules/art/foliage/leaves_plain.tres").duplicate()
	ivy.set_shader_parameter("sway", 0.0)
	ivy.set_shader_parameter("flutter", 0.025)
	_materials["leaves"] = ivy
	for look in _materials:
		var path := "%s%s.tres" % [FOLDER, look if look != "leaves" else "ivy"]
		ResourceSaver.save(_materials[look], path)
		_materials[look] = load(path)


func _solid(place: Transform3D, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	_solids.append({ "shape": shape, "place": place })


func _solid_post(place: Vector3, radius: float, height: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	_solids.append({ "shape": shape, "place": _at(place + Vector3.UP * height / 2.0) })


func _at(place: Vector3, turn := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), place)


## A box you can also stand on or bump into.
func _solid_box(kit: Kit, part: String, place: Transform3D, size: Vector3, colour: Color, bevel := 0.04) -> void:
	kit.box(part, place, size, colour, bevel)
	_solid(place, size)


# ---------------------------------------------------------------- buildings

func _shop(kit: Kit) -> void:
	_building(kit, 5, 4, func(x: int, z: int) -> int: return 2 if x + z < 6 else 1)


func _flats(kit: Kit) -> void:
	_building(kit, 6, 5, func(x: int, z: int) -> int: return 8 - maxi(0, x + z - 6) * 2)


func _long_flats(kit: Kit) -> void:
	_building(kit, 10, 4, func(x: int, z: int) -> int: return 6 - (3 if x > 6 and z > 1 else 0) - (2 if x == 9 else 0))


func _office(kit: Kit) -> void:
	_building(kit, 7, 6, func(x: int, z: int) -> int: return 15 - maxi(0, x - 3) * (1 + z / 2) - (1 if z == 0 else 0))


func _tower(kit: Kit) -> void:
	_building(kit, 7, 7, func(x: int, z: int) -> int:
		var edge := mini(mini(x, 6 - x), mini(z, 6 - z))
		return [22, 29, 31, 31][edge] - (x * 5 + z * 3) % 3)


func _ruined_tower(kit: Kit) -> void:
	_building(kit, 6, 6, func(x: int, z: int) -> int:
		return clampi(24 - maxi(0, x * 2 + z - 6) * 3 + (x * 7 + z * 5) % 3, 4, 24))


## The tallest thing in the city, seen from almost everywhere.
func _spire(kit: Kit) -> void:
	_building(kit, 13, 13, func(x: int, z: int) -> int:
		var edge := mini(mini(x, 12 - x), mini(z, 12 - z))
		return [7, 13, 22, 34, 46, 54, 58][edge] - (x * 5 + z * 3) % 3)
	var top := 57 * FLOOR
	for i in 3:
		kit.cylinder("metal", Vector3(0, top + i * 9.0, 0), Vector3(0, top + i * 9.0 + 9.5, 0), 1.6 - i * 0.5, STEEL, 6, 1.1 - i * 0.45)


## A concrete frame with window bays. "floors_at" gives the number of floors above each
## bay, so buildings can step back or be broken away.
func _building(kit: Kit, wide: int, deep: int, floors_at: Callable) -> void:
	var tops := {}
	for x in range(-1, wide + 1):
		for z in range(-1, deep + 1):
			var inside := x >= 0 and z >= 0 and x < wide and z < deep
			tops[Vector2i(x, z)] = maxi(floors_at.call(x, z), 0) if inside else 0
	var corner := Vector3(-wide * BAY / 2.0, 0.0, -deep * BAY / 2.0)
	for x in wide:
		for z in deep:
			var top: int = tops[Vector2i(x, z)]
			if top == 0:
				continue
			var middle := corner + Vector3((x + 0.5) * BAY, 0.0, (z + 0.5) * BAY)
			var roof := Vector3(middle.x, top * FLOOR, middle.z)
			kit.block("concrete", _at(roof), Vector3(BAY, 0.3, BAY), DARK_CONCRETE, ["-y"])
			for way: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var beside: int = tops[Vector2i(x, z) + way]
				if beside >= top:
					continue
				var out := Vector3(way.x, 0.0, way.y)
				_bay(kit, Transform3D(Basis.looking_at(-out), middle + out * BAY / 2.0), beside, top)
	_building_solids(tops, wide, deep, corner)


## One column of windows, from one floor up to another. It faces +z.
func _bay(kit: Kit, place: Transform3D, from: int, to: int) -> void:
	var low := from * FLOOR
	var high := to * FLOOR
	var tone := CONCRETE.darkened(kit.random.randf_range(0.0, 0.10))
	var half := BAY / 2.0
	# The dark inside, seen through the holes.
	kit.quad("concrete", place * Vector3(-half, low, -0.75), place * Vector3(-half, high, -0.75),
			place * Vector3(half, high, -0.75), place * Vector3(half, low, -0.75), INSIDE)
	var post := 0.42
	kit.block("concrete", place * _at(Vector3(-half, (low + high) / 2.0, -0.2)), Vector3(post * 2.0, high - low, 1.1), tone, ["-y", "-z"])
	for floor_ in range(from, to):
		var bottom := floor_ * FLOOR
		# Broken bays near the top show the dark inside only.
		var worn := kit.random.randf() < 0.13 + 0.45 * smoothstep(4.0, 0.0, to - floor_)
		kit.block("concrete", place * _at(Vector3(0, bottom + FLOOR - 0.25, -0.18)), Vector3(BAY, 0.5, 0.86), tone.darkened(0.06), ["-z", "x", "-x"])
		if worn or floor_ == 0:
			continue
		var sill := 1.05 if kit.random.randf() < 0.85 else 2.2
		var wall := tone.lerp(Color("a3866a"), kit.random.randf_range(0.0, 0.35))
		kit.block("concrete", place * _at(Vector3(0, bottom + sill / 2.0, -0.28)), Vector3(BAY - post * 2.0, sill, 0.3), wall, ["-z", "x", "-x", "-y"])
	if not kit.simple:
		var out := place.basis.z
		var side := place.basis.x * half
		var front := place.origin + out * 0.3
		if kit.random.randf() < 0.55:
			kit.ivy(front - side + Vector3.UP * high, front + side + Vector3.UP * high, out, kit.random.randf_range(2.0, 5.5), 0.8)
		if kit.random.randf() < 0.30:
			for floor_ in range(from + 1, mini(to, from + kit.random.randi_range(2, 7))):
				kit.ivy(front - side + Vector3.UP * (floor_ * FLOOR), front + side + Vector3.UP * (floor_ * FLOOR), out, 3.4, 0.7)


## Boxes over rows of bays with the same height.
func _building_solids(tops: Dictionary, wide: int, deep: int, corner: Vector3) -> void:
	for z in deep:
		var x := 0
		while x < wide:
			var top: int = tops[Vector2i(x, z)]
			var last := x
			while last + 1 < wide and tops[Vector2i(last + 1, z)] == top:
				last += 1
			if top > 0:
				var size := Vector3((last - x + 1) * BAY, top * FLOOR, BAY)
				_solid(_at(corner + Vector3(x * BAY, 0.0, z * BAY) + size / 2.0), size)
			x = last + 1


# ---------------------------------------------------------------- landmarks

func _fuel_station(kit: Kit) -> void:
	const WIDE := 22.0
	const DEEP := 12.0
	const UNDER := 5.2
	# Canopy: a deep rusty edge, beams underneath and a flat roof full of plants.
	kit.box("metal", _at(Vector3(0, UNDER + 0.62, DEEP / 2.0)), Vector3(WIDE + 0.5, 1.25, 0.35), RUST, 0.06)
	kit.box("metal", _at(Vector3(0, UNDER + 0.62, -DEEP / 2.0)), Vector3(WIDE + 0.5, 1.25, 0.35), RUST, 0.06)
	for side: float in [-1.0, 1.0]:
		kit.box("metal", _at(Vector3(side * WIDE / 2.0, UNDER + 0.62, 0)), Vector3(0.35, 1.25, DEEP), RUST, 0.06)
	kit.box("concrete", _at(Vector3(0, UNDER + 0.85, 0)), Vector3(WIDE, 0.4, DEEP), DARK_CONCRETE, 0.0)
	_solid(_at(Vector3(0, UNDER + 0.6, 0)), Vector3(WIDE + 0.5, 1.2, DEEP + 0.4))
	for i in 8:
		kit.box("metal", _at(Vector3(-WIDE / 2.0 + (i + 0.5) * WIDE / 8.0, UNDER + 0.42, 0)), Vector3(0.22, 0.5, DEEP - 0.4), RUST.darkened(0.35), 0.0)
	for z: float in [-3.2, 3.2]:
		kit.box("metal", _at(Vector3(0, UNDER + 0.2, z)), Vector3(WIDE - 0.4, 0.4, 0.35), RUST.darkened(0.2), 0.03)
	for x: float in [-7.4, 0.0, 7.4]:
		for z: float in [-3.2, 3.2]:
			_solid_box(kit, "concrete", _at(Vector3(x, UNDER / 2.0 - 0.5, z)), Vector3(0.8, UNDER + 1.0, 0.8), CREAM.darkened(0.18), 0.09)
			kit.box("metal", _at(Vector3(x, 0.55, z)), Vector3(0.92, 1.1, 0.92), RED, 0.05)
	# Pumps on two islands.
	for x: float in [-3.7, 3.7]:
		_solid_box(kit, "concrete", _at(Vector3(x, 0.0, 0)), Vector3(5.6, 0.44, 1.5), CONCRETE, 0.08)
		for side: float in [-1.3, 1.3]:
			_pump(kit, _at(Vector3(x + side, 0.22, 0), Vector3(0, 0.0 if side < 0.0 else PI, 0)))
	# The sign stands on the edge of the roof.
	var sign_at := _at(Vector3(-3.5, UNDER + 2.75, DEEP / 2.0 + 0.1), Vector3(-0.03, 0, 0.012))
	kit.box("metal", sign_at, Vector3(11.4, 3.3, 0.5), RED.darkened(0.05), 0.08)
	for edge: float in [-1.0, 1.0]:
		kit.box("metal", sign_at * _at(Vector3(0, edge * 1.6, 0.08)), Vector3(11.7, 0.22, 0.6), RUST.darkened(0.25), 0.04)
		kit.box("metal", sign_at * _at(Vector3(edge * 5.75, 0, 0.08)), Vector3(0.22, 3.4, 0.6), RUST.darkened(0.25), 0.04)
	_letters(kit, sign_at * _at(Vector3(0, 0, 0.27)), "FUEL", 2.1, CREAM)
	for x: float in [-7.0, -3.5, 0.0]:
		kit.cylinder("metal", Vector3(x, UNDER + 1.2, DEEP / 2.0 - 1.8), sign_at * Vector3(x + 3.5, 1.0, -0.2), 0.09, STEEL, 5)
	# The shop behind it.
	var shop := Vector3(1.0, 1.9, -13.0)
	kit.box("concrete", _at(shop), Vector3(15, 3.8, 7.5), CREAM.darkened(0.25), 0.1)
	_solid(_at(shop), Vector3(15, 3.8, 7.5))
	kit.box("metal", _at(shop + Vector3(0, 2.05, 0)), Vector3(15.7, 0.55, 8.2), RUST, 0.06)
	for i in 4:
		kit.box("metal", _at(shop + Vector3(-5.4 + i * 3.1, 0.1, 3.73)), Vector3(2.6, 1.9, 0.14), INSIDE if i != 1 else GLASS, 0.02)
	kit.box("metal", _at(shop + Vector3(6.1, -0.6, 3.73)), Vector3(1.3, 2.5, 0.14), INSIDE, 0.02)
	# Ivy over all of it.
	for pass_ in 2:
		kit.ivy(Vector3(-WIDE / 2.0, UNDER + 1.3, DEEP / 2.0 + 0.2), Vector3(WIDE / 2.0, UNDER + 1.3, DEEP / 2.0 + 0.2), Vector3.BACK, 3.4, 1.3)
	kit.ivy(Vector3(WIDE / 2.0 + 0.2, UNDER + 1.3, DEEP / 2.0), Vector3(WIDE / 2.0 + 0.2, UNDER + 1.3, -DEEP / 2.0), Vector3.RIGHT, 3.8, 1.6)
	kit.ivy(Vector3(-WIDE / 2.0 - 0.2, UNDER + 1.3, -DEEP / 2.0), Vector3(-WIDE / 2.0 - 0.2, UNDER + 1.3, DEEP / 2.0), Vector3.LEFT, 3.0, 1.4)
	kit.ivy(Vector3(WIDE / 2.0, UNDER + 1.3, -DEEP / 2.0 - 0.2), Vector3(-WIDE / 2.0, UNDER + 1.3, -DEEP / 2.0 - 0.2), Vector3.FORWARD, 2.6)
	kit.ivy(sign_at * Vector3(-5.8, 1.7, 0.3), sign_at * Vector3(-2.0, 1.7, 0.3), Vector3.BACK, 2.2, 1.6)
	kit.ivy(shop + Vector3(-7.8, 2.4, 4.1), shop + Vector3(7.8, 2.4, 4.1), Vector3.BACK, 2.4, 1.2)
	kit.ivy(shop + Vector3(7.9, 2.4, 4.1), shop + Vector3(7.9, 2.4, -4.1), Vector3.RIGHT, 3.2, 1.3)
	for x: float in [7.8, -7.0]:
		for height: float in [1.6, 3.0, 4.4]:
			kit.ivy(Vector3(x - 0.5, height, 3.65), Vector3(x + 0.5, height, 3.65), Vector3.BACK, 1.6, 2.5)


func _pump(kit: Kit, place: Transform3D) -> void:
	_solid_box(kit, "metal", place * _at(Vector3(0, 0.95, 0)), Vector3(0.95, 1.9, 0.62), RED, 0.07)
	kit.box("metal", place * _at(Vector3(0, 2.02, 0)), Vector3(1.02, 0.42, 0.68), CREAM.darkened(0.1), 0.05)
	kit.box("metal", place * _at(Vector3(0, 1.42, 0.31)), Vector3(0.70, 0.52, 0.06), INSIDE, 0.02)
	kit.box("metal", place * _at(Vector3(0, 0.75, 0.31)), Vector3(0.66, 0.6, 0.05), CREAM.darkened(0.25), 0.02)
	if not kit.simple:
		kit.tube("metal", PackedVector3Array([
			place * Vector3(0.48, 1.35, 0.0), place * Vector3(0.68, 0.9, 0.05), place * Vector3(0.66, 0.45, 0.1),
			place * Vector3(0.58, 0.7, 0.16), place * Vector3(0.52, 1.1, 0.16),
		]), PackedFloat32Array([0.035, 0.035, 0.035, 0.035, 0.05]), 5, TYRE)


## Block letters, made from straight strokes on a 3 by 5 grid.
func _letters(kit: Kit, place: Transform3D, text: String, height: float, colour: Color) -> void:
	const STROKES := {
		"F": [Rect2(0, 0, 0.8, 5), Rect2(0.8, 4.1, 2.0, 0.9), Rect2(0.8, 2.1, 1.5, 0.85)],
		"U": [Rect2(0, 0.0, 0.8, 5), Rect2(2.2, 0.0, 0.8, 5), Rect2(0.8, 0, 1.4, 0.9)],
		"E": [Rect2(0, 0, 0.8, 5), Rect2(0.8, 4.1, 2.0, 0.9), Rect2(0.8, 2.05, 1.6, 0.85), Rect2(0.8, 0, 2.0, 0.9)],
		"L": [Rect2(0, 0, 0.8, 5), Rect2(0.8, 0, 2.0, 0.9)],
	}
	var unit := height / 5.0
	var step := 3.9
	for i in text.length():
		var left := (i - text.length() / 2.0) * step + 0.45
		for stroke: Rect2 in STROKES[text[i]]:
			var middle := stroke.get_center()
			kit.box("metal", place * _at(Vector3((left + middle.x) * unit, (middle.y - 2.5) * unit, 0)),
					Vector3(stroke.size.x * unit, stroke.size.y * unit, 0.10), colour, 0.02)


func _water_tower(kit: Kit) -> void:
	const LEGS := 6
	const LOW := 24.0
	const TANK := 5.2
	kit.tube("metal", PackedVector3Array([
		Vector3(0, LOW - 2.2, 0), Vector3(0, LOW, 0), Vector3(0, LOW + 7.5, 0), Vector3(0, LOW + 7.9, 0), Vector3(0, LOW + 10.2, 0),
	]), PackedFloat32Array([0.7, TANK, TANK, TANK + 0.35, 0.5]), 16, Color("8d7a68"), Color("7c5b48"))
	for height: float in [0.3, 2.6, 5.0, 7.2]:
		_ring(kit, Vector3(0, LOW + height, 0), TANK + 0.05, 0.12, 16, RUST)
	kit.cylinder("metal", Vector3(0, -1, 0), Vector3(0, LOW - 2.0, 0), 0.55, STEEL, 8)
	# Walkway.
	kit.cylinder("metal", Vector3(0, LOW - 0.25, 0), Vector3(0, LOW, 0), TANK + 1.3, RUST.darkened(0.2), 16)
	_ring(kit, Vector3(0, LOW + 1.1, 0), TANK + 1.25, 0.05, 16, STEEL)
	for i in 16:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16)
		kit.cylinder("metal", way * (TANK + 1.25) + Vector3.UP * LOW, way * (TANK + 1.25) + Vector3.UP * (LOW + 1.1), 0.04, STEEL, 4)
	for i in LEGS:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / LEGS)
		var next := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / LEGS)
		var foot := way * 7.2 + Vector3.DOWN * 1.5
		var head := way * (TANK - 0.3) + Vector3.UP * (LOW + 0.5)
		kit.cylinder("metal", foot, head, 0.32, RUST, 6, 0.26)
		_solid_post(way * 6.8 + Vector3.DOWN, 0.45, 6.0)
		kit.box("concrete", _at(way * 7.1 + Vector3.DOWN * 0.3), Vector3(1.6, 1.6, 1.6), CONCRETE, 0.15)
		var other_foot := next * 7.2 + Vector3.DOWN * 1.5
		var other_head := next * (TANK - 0.3) + Vector3.UP * (LOW + 0.5)
		for k in 3:
			var a := foot.lerp(head, 0.08 + k * 0.30)
			var b := other_foot.lerp(other_head, 0.08 + k * 0.30)
			var c := foot.lerp(head, 0.38 + k * 0.30)
			var d := other_foot.lerp(other_head, 0.38 + k * 0.30)
			kit.cylinder("metal", c, d, 0.12, RUST.darkened(0.1), 4)
			kit.cylinder("metal", a, d, 0.06, STEEL, 3)
			kit.cylinder("metal", b, c, 0.06, STEEL, 3)
	_solid_post(Vector3(0, LOW - 0.3, 0), TANK + 1.2, 9.5)
	_solid_post(Vector3.DOWN, 0.6, LOW)
	for i in 16:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16) * (TANK + 0.3)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 16) * (TANK + 0.3)
		var out := (a + b).normalized()
		if i % 5 < 3:
			kit.ivy(a + Vector3.UP * (LOW + 7.9), b + Vector3.UP * (LOW + 7.9), out, 4.5, 1.6)
		kit.ivy(a * 1.22 + Vector3.UP * LOW, b * 1.22 + Vector3.UP * LOW, out, 2.6, 1.2)


func _ring(kit: Kit, middle: Vector3, radius: float, thick: float, sides: int, colour: Color, axis := Vector3.UP) -> void:
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	var start := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.RIGHT).normalized() * radius
	for i in sides + 1:
		points.append(middle + start.rotated(axis, TAU * i / sides))
		radii.append(thick)
	kit.tube("metal", points, radii, 5, colour, Color(-1, 0, 0), false)


## Stands in the x-y plane, so it is seen best from the z side.
func _ferris_wheel(kit: Kit) -> void:
	const RADIUS := 32.0
	const HUB := 37.0
	const CABINS := 20
	var middle := Vector3(0, HUB, 0)
	for side: float in [-2.0, 2.0]:
		var at := middle + Vector3(0, 0, side)
		_ring(kit, at, RADIUS, 0.38, 40, RUST, Vector3.BACK)
		_ring(kit, at, RADIUS * 0.80, 0.24, 40, RUST.darkened(0.15), Vector3.BACK)
		_ring(kit, at, 4.0, 0.3, 20, STEEL, Vector3.BACK)
		for i in CABINS:
			var way := Vector3.UP.rotated(Vector3.BACK, TAU * i / CABINS)
			var half := Vector3.UP.rotated(Vector3.BACK, TAU * (i + 0.5) / CABINS)
			kit.cylinder("metal", middle + Vector3(0, 0, side * 0.6) + way * 1.5, at + way * RADIUS, 0.14, STEEL, 4)
			kit.cylinder("metal", at + way * RADIUS * 0.80, at + half * RADIUS, 0.10, RUST, 3)
			kit.cylinder("metal", at + half * RADIUS, at + Vector3.UP.rotated(Vector3.BACK, TAU * (i + 1) / CABINS) * RADIUS * 0.80, 0.10, RUST, 3)
		# Legs.
		for lean: float in [-1.0, 1.0]:
			kit.cylinder("metal", Vector3(lean * 15.0, -2.0, side * 3.2), middle + Vector3(lean * 0.8, 0, side * 1.7), 0.85, STEEL, 7, 0.6)
			_solid(Transform3D(Basis.from_euler(Vector3(0, 0, lean * 0.37)), Vector3(lean * 13.0, 3.0, side * 3.1)), Vector3(1.7, 14.0, 1.7))
			for k in 3:
				var part := 0.25 + k * 0.22
				kit.cylinder("metal", Vector3(-15.0, -2, side * 3.2).lerp(middle + Vector3(0, 0, side * 1.7), part),
						Vector3(15.0, -2, side * 3.2).lerp(middle + Vector3(0, 0, side * 1.7), part), 0.28, STEEL, 5)
	kit.cylinder("metal", middle + Vector3(0, 0, -4.2), middle + Vector3(0, 0, 4.2), 1.5, RUST, 12)
	for i in CABINS:
		var way := Vector3.UP.rotated(Vector3.BACK, TAU * i / CABINS)
		kit.cylinder("metal", middle + way * RADIUS + Vector3(0, 0, -2), middle + way * RADIUS + Vector3(0, 0, 2), 0.16, STEEL, 5)
		if i in [3, 11, 16]:
			continue # some cabins have fallen off
		var hang := middle + way * RADIUS + Vector3.DOWN * 1.7
		var paint: Color = [RED, CREAM.darkened(0.1), Color("5f7f86"), Color("c08a3e")][i % 4]
		kit.box("metal", _at(hang + Vector3.DOWN * 0.7), Vector3(2.5, 1.1, 2.4), paint, 0.12)
		kit.box("metal", _at(hang + Vector3.UP * 1.25), Vector3(2.7, 0.28, 2.6), paint.darkened(0.2), 0.08)
		for x: float in [-1.05, 1.05]:
			for z: float in [-1.0, 1.0]:
				kit.cylinder("metal", hang + Vector3(x, -0.3, z), hang + Vector3(x, 1.2, z), 0.07, STEEL, 4)
	kit.box("concrete", _at(Vector3(0, -0.6, 0)), Vector3(36, 2.6, 11), CONCRETE, 0.2)
	_solid(_at(Vector3(0, -0.6, 0)), Vector3(36, 2.6, 11))
	for side: float in [-1.0, 1.0]:
		for lean: float in [-1.0, 1.0]:
			for k in 6:
				var spot := Vector3(lean * 15.0, -2.0, side * 3.4).lerp(middle, 0.10 + k * 0.05)
				kit.ivy(spot + Vector3(-1.0, 0, side * 0.6), spot + Vector3(1.0, 0, side * 0.6), Vector3(0, 0, side), 3.0, 2.0)


# ---------------------------------------------------------------- the broken overpass

const SPAN := 32.0
const ROAD_WIDE := 11.0

## Runs along x from 0 to SPAN. The road surface is at y = 0.
func _viaduct_span(kit: Kit) -> void:
	_deck(kit, 0.0, SPAN)


func _viaduct_broken(kit: Kit) -> void:
	# Three pieces of different length side by side make a torn edge.
	for lane in 4:
		var z := (lane - 1.5) * ROAD_WIDE / 4.0
		var end: float = [15.0, 19.5, 17.0, 11.5][lane]
		_solid_box(kit, "concrete", _at(Vector3(end / 2.0, -0.35, z)), Vector3(end, 0.7, ROAD_WIDE / 4.0), DARK_CONCRETE, 0.06)
		kit.box("concrete", _at(Vector3(end * 0.45, -1.35, z)), Vector3(end * 0.9, 1.5, 1.0), CONCRETE.darkened(0.12), 0.06)
		for bar in 4:
			var from := Vector3(end - 0.2, -0.35, z + (bar - 1.5) * 0.6)
			kit.tube("metal", PackedVector3Array([from, from + Vector3(1.0, -0.1, 0), from + Vector3(1.9, -0.7 - bar * 0.12, 0.2)]),
					PackedFloat32Array([0.05, 0.05, 0.04]), 4, RUST)
	for side: float in [-1.0, 1.0]:
		var long: float = 11.0 if side > 0.0 else 14.5
		_railing(kit, 0.0, long, side)
	kit.ivy(Vector3(11.8, 0.1, ROAD_WIDE / 2.0 - 2.0), Vector3(18.0, 0.1, -ROAD_WIDE / 2.0 + 2.0), Vector3.RIGHT, 5.0, 1.8)


func _deck(kit: Kit, from: float, to: float) -> void:
	var middle := (from + to) / 2.0
	var long := to - from
	_solid_box(kit, "concrete", _at(Vector3(middle, -0.35, 0)), Vector3(long, 0.7, ROAD_WIDE), DARK_CONCRETE, 0.08)
	for i in 4:
		kit.box("concrete", _at(Vector3(middle, -1.35, (i - 1.5) * 2.7)), Vector3(long, 1.5, 0.9), CONCRETE.darkened(0.12), 0.06)
	for side: float in [-1.0, 1.0]:
		_railing(kit, from, to, side)


func _railing(kit: Kit, from: float, to: float, side: float) -> void:
	var z := side * (ROAD_WIDE / 2.0 + 0.1)
	_solid_box(kit, "concrete", _at(Vector3((from + to) / 2.0, -0.05, z)), Vector3(to - from, 1.5, 0.45), CONCRETE, 0.07)
	kit.cylinder("metal", Vector3(from, 1.15, z), Vector3(to, 1.15, z), 0.08, RUST, 5)
	for i in int((to - from) / 4.0) + 1:
		kit.box("metal", _at(Vector3(minf(from + i * 4.0 + 0.2, to - 0.1), 0.9, z)), Vector3(0.12, 0.6, 0.12), RUST, 0.0)
	for pass_ in 2:
		kit.ivy(Vector3(from, 0.75, z + side * 0.2), Vector3(to, 0.75, z + side * 0.2), Vector3(0, 0, side), 5.5, 1.0)


## A pair of columns with a beam on top, 26 m tall so that it reaches down into any slope.
func _viaduct_pier(kit: Kit) -> void:
	const DEEP := 26.0
	kit.box("concrete", _at(Vector3(0, -2.8, 0)), Vector3(2.2, 1.5, ROAD_WIDE - 0.6), CONCRETE, 0.15)
	_solid(_at(Vector3(0, -2.8, 0)), Vector3(2.2, 1.5, ROAD_WIDE - 0.6))
	for z: float in [-3.0, 3.0]:
		_solid_box(kit, "concrete", _at(Vector3(0, -3.0 - DEEP / 2.0, z)), Vector3(1.9, DEEP, 2.1), CONCRETE.darkened(0.04), 0.22)
		for side: float in [-1.0, 1.0]:
			for k in 5:
				kit.ivy(Vector3(-0.9, -3.4 - k * 2.6, z + side * 1.08), Vector3(0.9, -3.4 - k * 2.6, z + side * 1.08), Vector3(0, 0, side), 3.4, 1.5)
			kit.ivy(Vector3(side * 1.0, -3.4, z - 1.0), Vector3(side * 1.0, -3.4, z + 1.0), Vector3(side, 0, 0), 5.0, 1.8)


# ---------------------------------------------------------------- wrecks

## Faces -z. Wheels sit flat on the ground, because the tyres are long gone.
func _car(kit: Kit) -> void:
	var paint: Color = Color("a08a6e").lerp(RUST, 0.35)
	var sections: Array[PackedVector3Array] = []
	for s: Array in [[-2.25, 0.42, 0.70, 0.74], [-2.15, 0.28, 0.82, 0.86], [-0.85, 0.25, 0.98, 0.90], [1.35, 0.25, 1.00, 0.90], [2.10, 0.30, 0.98, 0.86], [2.22, 0.45, 0.80, 0.78]]:
		sections.append(_car_ring(s[0], s[1], s[2], s[3]))
	kit.loft("metal", Transform3D.IDENTITY, sections, paint)
	_cabin(kit, paint, [[-0.95, 0.96, 0.78], [-0.25, 1.48, 0.62], [0.95, 1.50, 0.62], [1.60, 0.98, 0.76]], 0.95)
	_wheels(kit, [-1.45, 1.35], 0.86, 0.36)
	kit.box("metal", _at(Vector3(0, 0.48, -2.24)), Vector3(1.6, 0.18, 0.14), STEEL, 0.03)
	kit.box("metal", _at(Vector3(0, 0.50, 2.22)), Vector3(1.6, 0.18, 0.14), STEEL, 0.03)
	for x: float in [-0.58, 0.58]:
		kit.box("metal", _at(Vector3(x, 0.68, -2.22)), Vector3(0.32, 0.16, 0.08), CREAM.darkened(0.3), 0.02)
	_solid(_at(Vector3(0, 0.62, 0)), Vector3(1.8, 0.8, 4.4))
	_solid(_at(Vector3(0, 1.2, 0.35)), Vector3(1.4, 0.6, 1.7))
	kit.ivy(Vector3(-0.85, 1.0, 1.3), Vector3(-0.85, 1.0, 2.1), Vector3.LEFT, 0.7, 1.6)


func _van(kit: Kit) -> void:
	var paint: Color = Color("6f8076").lerp(RUST, 0.25)
	var sections: Array[PackedVector3Array] = []
	for s: Array in [[-2.5, 0.45, 0.85, 0.82], [-2.35, 0.3, 1.05, 0.94], [-1.75, 0.28, 1.25, 0.98], [2.45, 0.28, 1.25, 0.98], [2.55, 0.4, 1.2, 0.92]]:
		sections.append(_car_ring(s[0], s[1], s[2], s[3]))
	kit.loft("metal", Transform3D.IDENTITY, sections, paint)
	_cabin(kit, paint.lightened(0.06), [[-1.85, 1.22, 0.90], [-1.15, 2.05, 0.80], [2.40, 2.08, 0.82], [2.50, 1.22, 0.90]], 1.2)
	_wheels(kit, [-1.6, 1.55], 0.95, 0.40)
	kit.box("metal", _at(Vector3(0, 0.5, -2.5)), Vector3(1.8, 0.2, 0.14), STEEL, 0.03)
	_solid(_at(Vector3(0, 0.75, 0)), Vector3(1.95, 1.0, 5.0))
	_solid(_at(Vector3(0, 1.65, 0.6)), Vector3(1.7, 0.85, 3.7))


func _car_ring(z: float, low: float, high: float, half: float) -> PackedVector3Array:
	var waist := lerpf(low, high, 0.62)
	return PackedVector3Array([
		Vector3(-half * 0.92, low, z), Vector3(-half, waist, z), Vector3(-half * 0.94, high, z),
		Vector3(half * 0.94, high, z), Vector3(half, waist, z), Vector3(half * 0.92, low, z),
	])


## Four outlines from the windscreen to the back: z, height, half width.
func _cabin(kit: Kit, paint: Color, s: Array, base: float) -> void:
	var rings: Array[PackedVector3Array] = []
	for one: Array in s:
		rings.append(PackedVector3Array([
			Vector3(-s[0][2], base - 0.05, one[0]), Vector3(-one[2], one[1], one[0]),
			Vector3(one[2], one[1], one[0]), Vector3(s[0][2], base - 0.05, one[0]),
		]))
	kit.loft("metal", Transform3D.IDENTITY, rings, paint)
	# Empty windows, just in front of the body.
	var front := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		var middle := (a + b + c + d) / 4.0
		var out := (b - a).cross(c - a).normalized() * 0.012
		var points: Array[Vector3] = []
		for p: Vector3 in [a, b, c, d]:
			points.append(middle + (p - middle) * 0.82 + out)
		kit.quad("metal", points[3], points[2], points[1], points[0], INSIDE)
	front.call(rings[0][2] , rings[0][1], rings[1][1], rings[1][2])
	front.call(rings[3][1], rings[3][2], rings[2][2], rings[2][1])
	for part in 2:
		var from := lerpf(s[1][0], s[2][0], part * 0.52)
		var to := lerpf(s[1][0], s[2][0], 0.48 + part * 0.52)
		for side: float in [-1.0, 1.0]:
			var a := Vector3(side * s[0][2], base, from - (0.35 if part == 0 else 0.0))
			var b := Vector3(side * s[1][2], s[1][1] - 0.02, from)
			var c := Vector3(side * s[1][2], s[1][1] - 0.02, to)
			var d := Vector3(side * s[0][2], base, to + (0.3 if part == 1 else 0.0))
			if side < 0.0:
				front.call(d, c, b, a)
			else:
				front.call(a, b, c, d)


func _wheels(kit: Kit, places: Array, half: float, radius: float) -> void:
	for z: float in places:
		for side: float in [-1.0, 1.0]:
			var at := Vector3(side * half, radius * 0.92, z)
			kit.cylinder("metal", at - Vector3(side * 0.2, 0, 0), at + Vector3(side * 0.05, 0, 0), radius, TYRE, 12)
			kit.cylinder("metal", at, at + Vector3(side * 0.07, 0, 0), radius * 0.55, RUST, 8)


func _bus(kit: Kit) -> void:
	var paint := CREAM.darkened(0.06)
	const LONG := 11.0
	var rings: Array[PackedVector3Array] = []
	for s: Array in [[-LONG / 2.0, 0.10], [-LONG / 2.0 + 0.25, 0.0], [LONG / 2.0 - 0.25, 0.0], [LONG / 2.0, 0.10]]:
		var half: float = 1.27 - s[1]
		var low: float = 0.42 + s[1]
		var high: float = 3.05 - s[1]
		rings.append(PackedVector3Array([
			Vector3(-half, low, s[0]), Vector3(-half, high - 0.32, s[0]), Vector3(-half + 0.28, high, s[0]),
			Vector3(half - 0.28, high, s[0]), Vector3(half, high - 0.32, s[0]), Vector3(half, low, s[0]),
		]))
	kit.loft("metal", Transform3D.IDENTITY, rings, paint)
	for side: float in [-1.0, 1.0]:
		var turn := Vector3(0, side * PI / 2.0, 0)
		kit.box("metal", _at(Vector3(side * 1.275, 1.12, 0), turn), Vector3(LONG - 0.7, 0.26, 0.05), Color("b5652f"), 0.0)
		kit.box("metal", _at(Vector3(side * 1.275, 0.62, 0), turn), Vector3(LONG - 0.9, 0.36, 0.05), RUST, 0.0)
		for i in 7:
			var z := -LONG / 2.0 + 1.35 + i * 1.38
			var door := side > 0.0 and i in [0, 4]
			kit.box("metal", _at(Vector3(side * 1.275, 1.55 if door else 1.98, z), turn), Vector3(1.14, 2.0 if door else 1.02, 0.06),
					INSIDE if kit.random.randf() < 0.7 else GLASS, 0.0)
	kit.box("metal", _at(Vector3(0, 1.95, -LONG / 2.0 - 0.01)), Vector3(2.05, 1.2, 0.08), INSIDE, 0.0)
	kit.box("metal", _at(Vector3(0, 2.0, LONG / 2.0 + 0.01)), Vector3(1.7, 0.9, 0.08), INSIDE, 0.0)
	for z: float in [-LONG / 2.0 - 0.05, LONG / 2.0 + 0.05]:
		kit.box("metal", _at(Vector3(0, 0.55, z)), Vector3(2.4, 0.3, 0.2), STEEL, 0.04)
		for x: float in [-0.95, 0.95]:
			kit.box("metal", _at(Vector3(x, 0.98, z)), Vector3(0.3, 0.22, 0.12), CREAM.darkened(0.3), 0.03)
	kit.box("metal", _at(Vector3(0, 3.12, -1.5)), Vector3(1.4, 0.22, 2.4), STEEL.lightened(0.1), 0.05)
	_wheels(kit, [-3.5, 3.1], 1.2, 0.5)
	_solid(_at(Vector3(0, 1.72, 0)), Vector3(2.55, 2.65, LONG))
	kit.ivy(Vector3(-1.2, 3.0, 1.0), Vector3(-1.2, 3.0, 5.2), Vector3.LEFT, 1.6, 1.4)
	kit.ivy(Vector3(1.2, 3.0, 5.2), Vector3(1.2, 3.0, 2.2), Vector3.RIGHT, 1.8, 1.4)


# ---------------------------------------------------------------- street furniture

func _traffic_light(kit: Kit) -> void:
	kit.cylinder("metal", Vector3(0, -0.5, 0), Vector3(0, 6.4, 0), 0.13, STEEL, 7, 0.10)
	kit.tube("metal", PackedVector3Array([Vector3(0, 5.6, 0), Vector3(2.0, 6.3, 0), Vector3(6.4, 6.5, 0)]), PackedFloat32Array([0.09, 0.08, 0.06]), 6, STEEL)
	_solid_post(Vector3(0, -0.5, 0), 0.16, 7.0)
	var box := Vector3(6.2, 5.75, 0)
	kit.box("metal", _at(box, Vector3(0, 0, 0.05)), Vector3(0.44, 1.3, 0.36), Color("3c3f3a"), 0.05)
	for i in 3:
		kit.cylinder("metal", box + Vector3(0, 0.4 - i * 0.4, 0.17), box + Vector3(0, 0.4 - i * 0.4, 0.21), 0.15,
				[Color("a8392b"), Color("6e5526"), Color("2f5236")][i], 8)
	kit.ivy(Vector3(1.0, 6.0, 0.05), Vector3(4.5, 6.45, 0.05), Vector3.BACK, 1.5, 0.7)


func _lamp_post(kit: Kit) -> void:
	kit.tube("metal", PackedVector3Array([Vector3(0, -0.5, 0), Vector3(0, 7.2, 0), Vector3(0.5, 8.0, 0), Vector3(2.0, 8.2, 0)]),
			PackedFloat32Array([0.14, 0.09, 0.07, 0.06]), 6, STEEL)
	kit.box("metal", _at(Vector3(2.2, 8.15, 0)), Vector3(0.9, 0.16, 0.34), STEEL.darkened(0.3), 0.03)
	_solid_post(Vector3(0, -0.5, 0), 0.16, 8.0)


func _barrel(kit: Kit) -> void:
	kit.cylinder("metal", Vector3.ZERO, Vector3(0, 0.9, 0), 0.3, RED, 12)
	for y: float in [0.03, 0.3, 0.6, 0.87]:
		_ring(kit, Vector3(0, y, 0), 0.305, 0.025, 12, RUST)
	_solid_post(Vector3.ZERO, 0.31, 0.9)


## A long red cloth with a white sun, to hang on a wall. Faces +z.
func _banner(kit: Kit) -> void:
	const WIDE := 6.0
	const TALL := 13.0
	const ROWS := 9
	var cloth := func(x: float, y: float) -> Vector3:
		return Vector3(x, y, 0.35 * sin(y * 0.55 + x * 0.3) * (-y / TALL) + 0.10 * sin(x * 1.7 + y * 0.2))
	for i in ROWS:
		for k in 4:
			var x := -WIDE / 2.0 + k * WIDE / 4.0
			var y := -i * TALL / ROWS
			var ragged := 0.0 if i < ROWS - 1 else kit.random.randf_range(0.0, 0.9)
			kit.quad("metal", cloth.call(x, y - TALL / ROWS + ragged), cloth.call(x, y), cloth.call(x + WIDE / 4.0, y),
					cloth.call(x + WIDE / 4.0, y - TALL / ROWS + ragged), Color("a8321f"))
	var white := Color("e3d9c4")
	var middle := Vector2(0, -5.2)
	var lift := Vector3(0, 0, 0.12)
	for i in 12:
		var way := Vector2.UP.rotated(TAU * i / 12.0)
		var side := way.orthogonal() * 0.42
		var long := 2.45 if i % 2 == 0 else 1.95
		var spike := [middle + way * 1.25 + side, middle + way * long, middle + way * 1.25 - side]
		var points: Array[Vector3] = []
		for p: Vector2 in spike:
			points.append(cloth.call(p.x, p.y) + lift)
		kit.triangle("metal", points[2], points[1], points[0], white)
		var next := Vector2.UP.rotated(TAU * (i + 1) / 12.0)
		var ring: Array[Vector3] = []
		for p: Vector2 in [middle + way * 0.72, middle + way * 1.12, middle + next * 1.12, middle + next * 0.72]:
			ring.append(cloth.call(p.x, p.y) + lift)
		kit.quad("metal", ring[3], ring[2], ring[1], ring[0], white)
	kit.cylinder("metal", Vector3(-WIDE / 2.0 - 0.3, 0.05, 0.1), Vector3(WIDE / 2.0 + 0.3, 0.05, 0.1), 0.09, STEEL, 6)


# ---------------------------------------------------------------- rocks

func _rock_wall(kit: Kit) -> void:
	const GREY := Color("7f8279")
	for i in 7:
		var size := Vector3(kit.random.randf_range(3.5, 6.0), kit.random.randf_range(5.0, 9.0), kit.random.randf_range(3.0, 5.0))
		var at := Vector3(-13.0 + i * 4.3, size.y * 0.18, kit.random.randf_range(-1.8, 1.8))
		var turn := Vector3(kit.random.randf_range(-0.12, 0.12), kit.random.randf() * TAU, kit.random.randf_range(-0.12, 0.12))
		kit.rock("stone", _at(at, turn), size, GREY.lightened(kit.random.randf_range(0.0, 0.1)), 1 if kit.simple else 3, 14)
		_solid(_at(at, turn), size * 1.35)


func _flat_rocks(kit: Kit) -> void:
	const GREY := Color("8b887b")
	for i in 6:
		var size := Vector3(kit.random.randf_range(1.0, 2.6), kit.random.randf_range(0.30, 0.6), kit.random.randf_range(0.9, 1.9))
		var way := Vector3.RIGHT.rotated(Vector3.UP, i * 1.1 + kit.random.randf())
		var at := way * (0.6 + i * 0.75)
		var turn := Vector3(kit.random.randf_range(-0.1, 0.1), kit.random.randf() * TAU, kit.random.randf_range(-0.1, 0.1))
		kit.rock("stone", _at(at, turn), size, GREY.darkened(kit.random.randf_range(0.0, 0.12)), 1 if kit.simple else 2, 9)
		_solid(_at(at, turn), Vector3(size.x, size.y * 1.1, size.z) * 1.35)
