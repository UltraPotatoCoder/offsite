extends SceneTree
## Makes the trees, bushes and rocks, and a picture of each for far away.
##
##   godot --path . --script res://modules/art/build/build_plants.gd

const Kit := preload("res://modules/art/mesh_kit.gd")
const FOLDER := "res://modules/art/foliage/"
const PICTURE := 512
const GRID := 4

# Pictures in the leaf atlas.
const OAK := Vector2i(0, 0)
const BIRCH := Vector2i(1, 0)
const PINE := Vector2i(2, 0)
const WILLOW := Vector2i(3, 0)
const PALM := Vector2i(0, 1)
const FERN := Vector2i(1, 1)
const REEDS := Vector2i(2, 1)
const DRY_BUSH := Vector2i(3, 1)

const BARK := Color("6b5340")
const GREY_ROCK := Color("85877f")
const RED_ROCK := Color("b5683f")

var _materials: Dictionary[String, Dictionary] = {}
var _pictures: Image


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	_make_materials()
	_pictures = Image.create_empty(PICTURE * GRID, PICTURE * GRID, false, Image.FORMAT_RGBA8)
	for id in range(1, ScatterTypes.LIST.size()):
		var type: Dictionary = ScatterTypes.LIST[id]
		for level in 2:
			var kit := Kit.new(id * 101)
			call("_" + type["model"], kit, level)
			var mesh := kit.build(_materials[type.get("look", "plain")])
			ResourceSaver.save(mesh, "%s%s_%d.res" % [FOLDER, type["name"], level], ResourceSaver.FLAG_COMPRESS)
			if level == 0:
				await _take_picture(mesh, id, type["picture"])
			var count := 0
			for surface in mesh.get_surface_count():
				count += mesh.surface_get_array_index_len(surface) / 3
			print("%-14s level %d  %5d triangles  %s" % [type["name"], level, count, mesh.get_aabb()])
	_pictures.fix_alpha_edges()
	_pictures.save_png(FOLDER + "far_trees.png")
	quit()


## Bark, rock and leaves in three looks: plain, snowy and light (birch).
func _make_materials() -> void:
	var brush: Texture2D = load("res://modules/art/brush.png")
	var leaves: Texture2D = load(FOLDER + "leaves.png")
	for look: String in ["plain", "snowy"]:
		var bark := ShaderMaterial.new()
		bark.shader = load("res://modules/art/painted.gdshader")
		bark.set_shader_parameter("brush", brush)
		bark.set_shader_parameter("brush_size", 3.0)
		bark.set_shader_parameter("drip_strength", 0.35)
		bark.set_shader_parameter("moss", 0.30)
		var rock := bark.duplicate()
		rock.set_shader_parameter("brush_size", 6.0)
		rock.set_shader_parameter("tone_strength", 0.5)
		rock.set_shader_parameter("drip_strength", 0.12)
		rock.set_shader_parameter("moss", 0.55)
		var dry_rock := rock.duplicate()
		dry_rock.set_shader_parameter("moss", 0.0)
		var leaf := ShaderMaterial.new()
		leaf.shader = load(FOLDER + "foliage.gdshader")
		leaf.set_shader_parameter("leaves", leaves)
		leaf.set_shader_parameter("tint_a", Color(0.88, 0.92, 0.86))
		leaf.set_shader_parameter("tint_b", Color(1.08, 1.04, 0.94))
		if look == "snowy":
			for material: ShaderMaterial in [bark, rock, dry_rock]:
				material.set_shader_parameter("moss", 0.0)
				material.set_shader_parameter("snow", 1.0)
			leaf.set_shader_parameter("snow", 1.0)
		var set_: Dictionary[String, Material] = { "bark": bark, "rock": rock, "dry_rock": dry_rock, "leaves": leaf }
		for part in set_:
			var path := "%s%s_%s.tres" % [FOLDER, part, look]
			ResourceSaver.save(set_[part], path)
			set_[part] = load(path)
		_materials[look] = set_


func _take_picture(mesh: Mesh, id: int, size: float) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(PICTURE, PICTURE) * 2
	view.transparent_bg = true
	view.own_world_3d = true
	view.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var model := MeshInstance3D.new()
	model.mesh = mesh
	view.add_child(model)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = size
	camera.position = Vector3(0.0, size / 2.0, 60.0)
	camera.far = 200.0
	view.add_child(camera)
	root.add_child(view)
	for i in 4:
		await process_frame
	var picture := view.get_texture().get_image()
	view.queue_free()
	picture.convert(Image.FORMAT_RGBA8)
	picture.resize(PICTURE, PICTURE, Image.INTERPOLATE_LANCZOS)
	var index := id - 1
	_pictures.blit_rect(picture, Rect2i(0, 0, PICTURE, PICTURE), Vector2i(index % GRID, index / GRID) * PICTURE)


# ---------------------------------------------------------------- trees

func _trunk(kit: Kit, height: float, radius: float, sides: int, colour: Color, bend := 0.25, top := 0.25) -> PackedVector3Array:
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	var lean := Vector3(kit.random.randf_range(-1, 1), 0, kit.random.randf_range(-1, 1)) * bend
	var steps := 5
	for i in steps + 1:
		var t := float(i) / steps
		points.append(Vector3(0, -0.6 + (height + 0.6) * t, 0) + lean * sin(t * 2.4) * height * 0.12)
		radii.append(radius * (1.55 if i == 0 else 1.0) * lerpf(1.0, top, t))
	kit.tube("bark", points, radii, sides, colour.darkened(0.12), colour.lightened(0.06))
	return points


## Leaf cards over a few round clumps. Lower and inner cards are darker.
func _clump(kit: Kit, cell: Vector2i, centre: Vector3, size: Vector3, count: int, card: float, crown: Vector3) -> void:
	for i in count:
		# Spread evenly over a ball.
		var y := 1.0 - 2.0 * (i + 0.5) / count
		var angle := i * 2.39996 + kit.random.randf() * 0.5
		var out := Vector3(cos(angle) * sqrt(1.0 - y * y), y, sin(angle) * sqrt(1.0 - y * y))
		var place := centre + out * size * kit.random.randf_range(0.72, 1.0)
		var facing := (out + Vector3(kit.random.randfn(), kit.random.randfn(), kit.random.randfn()) * 0.35).normalized()
		var right := facing.cross(Vector3.UP if absf(facing.y) < 0.9 else Vector3.RIGHT).normalized()
		var up := right.cross(facing)
		var turn := kit.random.randf() * TAU
		var r := (right * cos(turn) + up * sin(turn)) * card * 0.5
		var u := (up * cos(turn) - right * sin(turn)) * card * 0.5
		var light := 0.62 + 0.40 * clampf(0.5 + 0.5 * out.y + 0.25 * (centre.y - crown.y) / size.y, 0.0, 1.0)
		kit.card(cell, place, r, u, Color(light, light, light), crown)


func _oak(kit: Kit, level: int) -> void:
	var trunk := _trunk(kit, 5.8, 0.36, 9 if level == 0 else 5, BARK)
	var crown := Vector3(0.2, 6.6, 0.0)
	var clumps: Array[Vector3] = [Vector3(0, 8.4, 0), Vector3(2.4, 6.6, 0.8), Vector3(-2.2, 6.9, 1.1),
			Vector3(0.5, 6.4, -2.5), Vector3(-0.8, 6.0, 2.6), Vector3(-1.8, 6.1, -1.7), Vector3(1.9, 7.2, -1.2)]
	for i in clumps.size():
		var size := Vector3(1.9, 1.45, 1.9) * kit.random.randf_range(0.9, 1.15)
		if i > 0:
			var from := trunk[3 + i % 2]
			kit.tube("bark", PackedVector3Array([from, from.lerp(clumps[i], 0.5) + Vector3.DOWN * 0.3, clumps[i]]),
					PackedFloat32Array([0.16, 0.11, 0.05]), 5 if level == 0 else 3, BARK)
		_clump(kit, OAK, clumps[i], size, 26 if level == 0 else 8, 1.75 if level == 0 else 2.9, crown)


func _birch(kit: Kit, level: int) -> void:
	var trunk := _trunk(kit, 9.5, 0.17, 7 if level == 0 else 4, Color("cfcabb"), 0.35, 0.2)
	var crown := Vector3(0.0, 7.2, 0.0)
	for i in 6:
		var angle := i * 2.2
		var y := lerpf(4.4, 9.8, i / 5.0)
		var reach := lerpf(1.35, 0.25, i / 5.0)
		var centre := Vector3(cos(angle) * reach, y, sin(angle) * reach) + trunk[3] * Vector3(1, 0, 1)
		_clump(kit, BIRCH, centre, Vector3(1.35, 1.15, 1.35) * lerpf(1.0, 0.75, i / 5.0),
				22 if level == 0 else 7, 1.5 if level == 0 else 2.5, crown)


func _pine(kit: Kit, level: int) -> void:
	const HEIGHT := 13.0
	_trunk(kit, HEIGHT, 0.27, 8 if level == 0 else 4, Color("5e4636"), 0.08, 0.08)
	var whorls := 23 if level == 0 else 10
	for i in whorls:
		var t := float(i) / (whorls - 1)
		var y := lerpf(1.7, HEIGHT - 0.3, pow(t, 0.92))
		var reach := lerpf(3.3, 0.55, pow(t, 0.95)) * kit.random.randf_range(0.88, 1.1)
		var count := 7 if level == 0 else 5
		for k in count:
			var angle := TAU * k / count + i * 0.9 + kit.random.randf() * 0.35
			var out := Vector3(cos(angle), 0, sin(angle))
			var droop := lerpf(-0.42, 0.25, t)
			var along := (out + Vector3.UP * droop).normalized()
			var side := along.cross(Vector3.UP).normalized()
			var roll := kit.random.randf_range(-0.95, 0.95)
			var across := side * cos(roll) + side.cross(along) * sin(roll)
			var wide := reach * (0.60 if level == 0 else 0.85)
			var light := lerpf(0.60, 1.0, t) * kit.random.randf_range(0.88, 1.05)
			kit.card(PINE, Vector3(0, y, 0) + along * reach * 0.5, along * reach * 0.55, across * wide,
					Color(light, light, light), Vector3(0, y - 1.6, 0))
	# The tip.
	for k in 2:
		var side := Vector3(cos(k * PI / 2), 0, sin(k * PI / 2))
		kit.card(PINE, Vector3(0, HEIGHT + 0.1, 0), Vector3.UP * 0.9, side * 0.45, Color.WHITE, Vector3(0, HEIGHT - 2, 0))


func _dead_tree(kit: Kit, level: int) -> void:
	var colour := Color("8b7b68")
	var trunk := _trunk(kit, 6.8, 0.28, 8 if level == 0 else 5, colour, 0.8, 0.22)
	for i in (9 if level == 0 else 5):
		var from := trunk[2 + i % 4]
		var angle := i * 2.4 + 0.4
		var out := Vector3(cos(angle), 0.75, sin(angle)) * kit.random.randf_range(1.0, 1.9)
		var middle := from + out * 0.6
		var tip := middle + (out * 0.5).rotated(Vector3.UP, 0.7) + Vector3.UP * 0.5
		kit.tube("bark", PackedVector3Array([from, middle, tip]), PackedFloat32Array([0.11, 0.07, 0.015]),
				5 if level == 0 else 3, colour)
		if level == 0:
			kit.tube("bark", PackedVector3Array([middle, middle + out.rotated(Vector3.UP, -0.9) * 0.5]),
					PackedFloat32Array([0.05, 0.012]), 4, colour)


func _willow(kit: Kit, level: int) -> void:
	var trunk := _trunk(kit, 4.6, 0.42, 9 if level == 0 else 5, Color("665642"), 0.6, 0.5)
	var crown := Vector3(0.0, 5.0, 0.0)
	_clump(kit, BIRCH, trunk[5] + Vector3(0, 1.3, 0), Vector3(2.5, 1.2, 2.5), 34 if level == 0 else 11, 1.9 if level == 0 else 3.0, crown)
	var rings := 3 if level == 0 else 2
	for ring in rings:
		var count := (8 + ring * 4) if level == 0 else 6 + ring * 2
		for k in count:
			var angle := TAU * k / count + ring * 0.4
			var reach := lerpf(1.6, 3.7, float(ring) / (rings - 1))
			var out := Vector3(cos(angle), 0, sin(angle))
			var side := out.cross(Vector3.UP).rotated(Vector3.UP, kit.random.randf_range(-0.4, 0.4))
			var tall := kit.random.randf_range(1.7, 2.2)
			var top := lerpf(6.2, 5.2, float(ring) / (rings - 1))
			var light := lerpf(0.68, 1.0, float(ring) / (rings - 1))
			kit.card(WILLOW, trunk[5] * Vector3(1, 0, 1) + out * reach + Vector3.UP * (top - tall),
					side * (1.25 if level == 0 else 1.9), (Vector3.UP - out * 0.18) * tall, Color(light, light, light), crown)


func _palm(kit: Kit, level: int) -> void:
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 7:
		var t := i / 6.0
		points.append(Vector3(1.5 * t * t, -0.5 + 7.3 * t, 0.3 * sin(t * 3.0)))
		radii.append(lerpf(0.30, 0.17, t))
	kit.tube("bark", points, radii, 8 if level == 0 else 5, Color("917a57"), Color("a99269"))
	var top := points[-1]
	var count := 15 if level == 0 else 9
	for k in count:
		var angle := TAU * k / count + (k % 2) * 0.2
		var out := Vector3(cos(angle), 0, sin(angle))
		var rise := 0.9 if k % 2 == 0 else 0.35
		var path := PackedVector3Array()
		for i in 5:
			var t := i / 4.0
			path.append(top + out * 3.1 * t + Vector3.UP * (rise * 2.0 * t - (1.6 + rise) * 1.5 * t * t))
		kit.frond(PALM, path, 0.62, Color.WHITE * (0.85 + 0.15 * (k % 2)), top + Vector3.DOWN * 1.5)


func _cactus(kit: Kit, level: int) -> void:
	var sides := 10 if level == 0 else 6
	var colour := Color("5d7a43")
	var bodies: Array[PackedVector3Array] = [
		PackedVector3Array([Vector3(0, -0.4, 0), Vector3(0, 1.5, 0), Vector3(0, 3.4, 0), Vector3(0, 4.3, 0), Vector3(0, 4.55, 0)]),
		PackedVector3Array([Vector3(0.2, 1.7, 0), Vector3(1.0, 1.75, 0), Vector3(1.2, 2.1, 0), Vector3(1.2, 3.2, 0), Vector3(1.2, 3.4, 0)]),
		PackedVector3Array([Vector3(-0.2, 2.2, 0.1), Vector3(-0.85, 2.25, 0.3), Vector3(-1.0, 2.6, 0.35), Vector3(-1.0, 3.5, 0.35), Vector3(-1.0, 3.7, 0.35)]),
	]
	for i in bodies.size():
		var r := 0.36 if i == 0 else 0.23
		kit.tube("bark", bodies[i], PackedFloat32Array([r, r * 1.05, r, r * 0.8, r * 0.25]), sides, colour.darkened(0.12), colour.lightened(0.12))


# ---------------------------------------------------------------- bushes

func _bush(kit: Kit, level: int) -> void:
	for i in 3:
		var angle := i * 2.1
		_clump(kit, OAK, Vector3(cos(angle) * 0.55, 0.62, sin(angle) * 0.55), Vector3(0.75, 0.6, 0.75),
				13 if level == 0 else 4, 1.05 if level == 0 else 1.6, Vector3(0, 0.1, 0))


func _crossed(kit: Kit, cell: Vector2i, size: Vector2, count: int) -> void:
	for k in count:
		var side := Vector3(cos(PI * k / count), 0, sin(PI * k / count))
		var out := side.cross(Vector3.UP) * kit.random.randf_range(-0.2, 0.2)
		kit.card(cell, Vector3(0, size.y / 2.0 - 0.06, 0) + out, side * size.x / 2.0, Vector3.UP * size.y / 2.0, Color.WHITE, Vector3(0, -0.8, 0))


func _dry_bush(kit: Kit, level: int) -> void:
	_crossed(kit, DRY_BUSH, Vector2(1.7, 1.35), 4 if level == 0 else 2)


func _reeds(kit: Kit, level: int) -> void:
	_crossed(kit, REEDS, Vector2(1.7, 2.1), 4 if level == 0 else 2)


func _fern(kit: Kit, level: int) -> void:
	var count := 12 if level == 0 else 6
	for k in count:
		var angle := TAU * k / count + kit.random.randf() * 0.4
		var out := Vector3(cos(angle), 0, sin(angle))
		var path := PackedVector3Array()
		for i in 4:
			var t := i / 3.0
			path.append(out * 1.05 * t + Vector3.UP * (1.5 * t - 1.15 * t * t))
		kit.frond(FERN, path, 0.15 if level == 0 else 0.24, Color.WHITE * (0.8 + 0.2 * (k % 2)), Vector3(0, -0.6, 0))


# ---------------------------------------------------------------- rocks

func _boulder(kit: Kit, level: int) -> void:
	kit.rock("rock", Transform3D(Basis(), Vector3(0, 0.45, 0)), Vector3(1.35, 1.05, 1.2), GREY_ROCK, 2 if level == 0 else 1)
	if level == 0:
		kit.rock("rock", Transform3D(Basis(Vector3.UP, 1.0), Vector3(1.15, 0.12, 0.5)), Vector3(0.5, 0.42, 0.45), GREY_ROCK, 1)


func _slab(kit: Kit, level: int) -> void:
	kit.rock("rock", Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0, 0.12, 0)), Vector3(2.3, 0.55, 1.7), GREY_ROCK, 2 if level == 0 else 1, 14)
	if level == 0:
		kit.rock("rock", Transform3D(Basis(Vector3.UP, 0.6), Vector3(1.1, 0.42, -0.4)), Vector3(1.0, 0.4, 0.8), GREY_ROCK.lightened(0.06), 1)


func _red_boulder(kit: Kit, level: int) -> void:
	kit.rock("dry_rock", Transform3D(Basis(), Vector3(0, 0.6, 0)), Vector3(1.4, 1.35, 1.25), RED_ROCK, 2 if level == 0 else 1)
	if level == 0:
		kit.rock("dry_rock", Transform3D(Basis(Vector3.UP, 2.0), Vector3(-1.2, 0.1, 0.6)), Vector3(0.55, 0.4, 0.5), RED_ROCK, 1)
