extends SceneTree
## Builds a bridge wherever a paved road crosses water, after build_map.gd has placed the
## roads and rivers. Saves them all in modules/world/bridges.tscn.
##
##   godot --path . --script res://modules/world/build/build_bridges.gd

const Kit := preload("res://modules/art/mesh_kit.gd")
const OUTPUT := "res://modules/world/data/bridges/"
const HALF_WIDE := 5.2
const STEP := 4.0
const PIER_EVERY := 24.0
const CONCRETE := Color("8d897d")
const DARK := Color("6f6e67")
## Matches the cracked road on the ground.
const ROAD := Color("55564f")
const RUST := Color("8a4630")

var _terrain: Terrain3D
var _materials: Dictionary[String, Material] = {
	"concrete": load("res://modules/art/structures/concrete.tres"),
	"metal": load("res://modules/art/structures/metal.tres"),
	"leaves": load("res://modules/art/structures/ivy.tres"),
}


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	_terrain = Terrain3D.new()
	_terrain.vertex_spacing = 2.0
	root.add_child(_terrain)
	var camera := Camera3D.new()
	root.add_child(camera)
	_terrain.set_camera(camera)
	_terrain.data_directory = "res://modules/world/data/terrain"
	await process_frame

	var all := Node3D.new()
	all.name = "Bridges"
	var paths: MapPaths = load("res://modules/world/data/paths.res")
	var built := PackedVector3Array()
	for road in paths.roads:
		if not road["paved"]:
			continue
		var points: PackedVector3Array = road["points"]
		var first := -1
		for i in points.size():
			if road["bridge"][i] == 1 and first < 0:
				first = i
			elif road["bridge"][i] == 0 and first >= 0:
				var middle := points[(first + i) / 2]
				var known := false
				for other in built:
					known = known or other.distance_to(middle) < 60.0
				if not known: # two roads can share a bridge
					built.append(middle)
					_bridge(all, points.slice(maxi(first - 1, 0), i + 1), built.size())
				first = -1
	var scene := PackedScene.new()
	scene.pack(all)
	ResourceSaver.save(scene, "res://modules/world/bridges.tscn")
	print("%d bridges" % built.size())
	quit()


func _bridge(all: Node3D, points: PackedVector3Array, number: int) -> void:
	var curve := Curve3D.new()
	for i in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var reach_in := points[i].distance_to(points[maxi(i - 1, 0)]) / 3.0
		var reach_out := points[i].distance_to(points[mini(i + 1, points.size() - 1)]) / 3.0
		curve.add_point(points[i], -along * reach_in, along * reach_out)
	var long := curve.get_baked_length()
	var steps := maxi(roundi(long / STEP), 2)
	var origin := points[points.size() / 2]

	var body := StaticBody3D.new()
	body.name = "Bridge%d" % number
	body.position = origin
	for level in 2:
		var kit := Kit.new(number)
		kit.simple = level == 1
		var faces := PackedVector3Array()
		var line := PackedVector3Array()
		var sides := PackedVector3Array()
		for i in steps + 1:
			var at := curve.sample_baked(long * i / steps, true)
			var ahead := curve.sample_baked(minf(long * i / steps + 1.0, long), true) - curve.sample_baked(maxf(long * i / steps - 1.0, 0.0), true)
			line.append(at - origin + Vector3.UP * 0.05)
			sides.append(Vector3(-ahead.z, 0.0, ahead.x).normalized())
		for i in steps:
			_piece(kit, line[i], line[i + 1], sides[i], sides[i + 1], faces)
			for side: float in [-1.0, 1.0]:
				# Pieces of the railing are missing here and there.
				if kit.random.randf() < 0.12 and i > 0 and i < steps - 1:
					continue
				_railing(kit, line[i] + sides[i] * side * HALF_WIDE, line[i + 1] + sides[i + 1] * side * HALF_WIDE, sides[i] * side, faces)
		var piers := maxi(roundi(long / PIER_EVERY), 1)
		for i in range(1, piers):
			var k := roundi(float(i) / piers * steps)
			_pier(kit, body, line[k], sides[k], origin, level)
		var path := "%sbridge_%d_%d.res" % [OUTPUT, number, level]
		ResourceSaver.save(kit.build(_materials), path, ResourceSaver.FLAG_COMPRESS)
		var model := MeshInstance3D.new()
		model.name = "Far" if level else "Near"
		model.mesh = load(path)
		model.visibility_range_begin = 350.0 if level else 0.0
		model.visibility_range_end = 4000.0 if level else 350.0
		body.add_child(model)
		if level == 0:
			var shape := ConcavePolygonShape3D.new()
			shape.backface_collision = true
			shape.set_faces(faces)
			var solid := CollisionShape3D.new()
			solid.name = "Solid"
			solid.shape = shape
			body.add_child(solid)
	all.add_child(body)
	body.owner = all
	for child in body.get_children():
		child.owner = all


## One stretch of road with the beams under it.
func _piece(kit: Kit, a: Vector3, b: Vector3, side_a: Vector3, side_b: Vector3, faces: PackedVector3Array) -> void:
	var left_a := a - side_a * HALF_WIDE
	var right_a := a + side_a * HALF_WIDE
	var left_b := b - side_b * HALF_WIDE
	var right_b := b + side_b * HALF_WIDE
	kit.quad("concrete", left_a, left_b, right_b, right_a, ROAD)
	faces.append_array([left_a, left_b, right_b, left_a, right_b, right_a])
	var down := Vector3.DOWN * 0.7
	kit.quad("concrete", left_a + down, right_a + down, right_b + down, left_b + down, DARK.darkened(0.2))
	for beam: float in [-0.92, -0.32, 0.32, 0.92]:
		var from := a + side_a * HALF_WIDE * beam + Vector3.DOWN * 1.25
		var to := b + side_b * HALF_WIDE * beam + Vector3.DOWN * 1.25
		kit.block("concrete", Transform3D(Basis.looking_at(to - from), (from + to) / 2.0),
				Vector3(0.7, 1.2, from.distance_to(to) + 0.05), CONCRETE.darkened(0.12), ["z", "-z"])


func _railing(kit: Kit, from: Vector3, to: Vector3, out: Vector3, faces: PackedVector3Array) -> void:
	var place := Transform3D(Basis.looking_at(to - from), (from + to) / 2.0)
	kit.block("concrete", place.translated(Vector3.UP * 0.05), Vector3(0.45, 1.5, from.distance_to(to) + 0.05), CONCRETE)
	kit.cylinder("metal", from + Vector3.UP * 1.15, to + Vector3.UP * 1.15, 0.07, RUST, 5)
	kit.box("metal", Transform3D(place.basis, from + Vector3.UP * 0.95), Vector3(0.12, 0.5, 0.12), RUST, 0.0)
	var high := Vector3.UP * 1.2
	faces.append_array([from, to, to + high, from, to + high, from + high])
	var edge := out * 0.24 + Vector3.UP * 0.8
	kit.ivy(from + edge, to + edge, out, 4.0, 1.5)


func _pier(kit: Kit, body: StaticBody3D, top: Vector3, side: Vector3, origin: Vector3, level: int) -> void:
	var turn := Basis.looking_at(side.cross(Vector3.UP))
	kit.box("concrete", Transform3D(turn, top + Vector3.DOWN * 2.3), Vector3(HALF_WIDE * 2.0 - 0.8, 1.0, 1.7), CONCRETE, 0.12)
	for lean: float in [-1.0, 1.0]:
		var at := top + side * lean * 2.9
		var ground := _terrain.data.get_height(at + origin) - origin.y - 2.0
		var tall := maxf(at.y - 2.8 - ground, 1.0)
		var place := Transform3D(turn, Vector3(at.x, ground + tall / 2.0, at.z))
		kit.box("concrete", place, Vector3(1.5, tall, 1.5), CONCRETE.darkened(0.05), 0.18)
		if level == 0:
			var shape := BoxShape3D.new()
			shape.size = Vector3(1.5, tall, 1.5)
			var solid := CollisionShape3D.new()
			solid.name = "Pier%d" % (body.get_child_count() + 1)
			solid.shape = shape
			solid.transform = place
			body.add_child(solid)
