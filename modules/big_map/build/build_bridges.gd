extends "res://modules/world/build/build_bridges.gd"
## Builds a bridge wherever a paved road of the island crosses water, in the same style as in
## modules/world. Run it after build_map.gd. It also works without a graphics card:
##
##   godot --headless --path . --script res://modules/big_map/build/build_bridges.gd

const DATA := "res://modules/big_map/data/"
## Long bridges are made of pieces, so that only the near ones show their detail.
const PIECE := 192.0


func _build() -> void:
	_terrain = Terrain3D.new()
	_terrain.vertex_spacing = 2.0
	_terrain.region_size = 1024
	root.add_child(_terrain)
	var camera := Camera3D.new()
	root.add_child(camera)
	_terrain.set_camera(camera)
	await process_frame

	var all := Node3D.new()
	all.name = "Bridges"
	var paths: MapPaths = load(DATA + "paths.res")
	var built := PackedVector3Array()
	for road in paths.roads:
		if not road["paved"]:
			continue
		var points: PackedVector3Array = road["points"]
		var first := -1
		for i in points.size():
			if road["bridge"][i] == 1 and first < 0:
				first = i
			elif first >= 0 and (road["bridge"][i] == 0 or i == points.size() - 1):
				var middle := points[(first + i) / 2]
				var known := false
				for other in built:
					known = known or other.distance_to(middle) < 60.0
				if not known: # two roads can share a bridge
					built.append(middle)
					_long_bridge(all, points.slice(maxi(first - 1, 0), i + 1), built.size())
				first = -1
	var scene := PackedScene.new()
	scene.pack(all)
	ResourceSaver.save(scene, DATA + "bridges.scn", ResourceSaver.FLAG_COMPRESS)
	print("%d bridges, in %d pieces" % [built.size(), all.get_child_count()])
	quit()


func _long_bridge(all: Node3D, points: PackedVector3Array, number: int) -> void:
	var curve := Curve3D.new()
	for i in points.size():
		_load_ground(points[i])
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var reach_in := points[i].distance_to(points[maxi(i - 1, 0)]) / 3.0
		var reach_out := points[i].distance_to(points[mini(i + 1, points.size() - 1)]) / 3.0
		curve.add_point(points[i], -along * reach_in, along * reach_out)
	var long := curve.get_baked_length()
	var pieces := maxi(ceili(long / PIECE), 1)
	for piece in pieces:
		_bridge_piece(all, curve, long * piece / pieces, long * (piece + 1) / pieces, number, piece)


func _bridge_piece(all: Node3D, curve: Curve3D, from: float, to: float, number: int, piece: int) -> void:
	var long := curve.get_baked_length()
	var steps := maxi(roundi((to - from) / STEP), 2)
	var origin := curve.sample_baked((from + to) / 2.0, true)
	var body := StaticBody3D.new()
	body.name = "Bridge%d_%d" % [number, piece]
	body.position = origin
	for level in 2:
		var kit := Kit.new(number * 100 + piece)
		kit.simple = level == 1
		var faces := PackedVector3Array()
		var line := PackedVector3Array()
		var sides := PackedVector3Array()
		for i in steps + 1:
			var at := lerpf(from, to, float(i) / steps)
			var ahead := curve.sample_baked(minf(at + 1.0, long), true) - curve.sample_baked(maxf(at - 1.0, 0.0), true)
			line.append(curve.sample_baked(at, true) - origin + Vector3.UP * 0.05)
			sides.append(Vector3(-ahead.z, 0.0, ahead.x).normalized())
		for i in steps:
			_piece(kit, line[i], line[i + 1], sides[i], sides[i + 1], faces)
			for side: float in [-1.0, 1.0]:
				# Pieces of the railing are missing here and there.
				if kit.random.randf() < 0.12 and i > 0 and i < steps - 1:
					continue
				_railing(kit, line[i] + sides[i] * side * HALF_WIDE, line[i + 1] + sides[i + 1] * side * HALF_WIDE,
						sides[i] * side, faces)
		# No pier at either end of the whole bridge, and one below every joint.
		var piers := maxi(roundi((to - from) / PIER_EVERY), 1)
		for i in range(0 if from > 0.0 else 1, piers):
			var k := roundi(float(i) / piers * steps)
			_pier(kit, body, line[k], sides[k], origin, level)
		var model := MeshInstance3D.new()
		model.name = "Far" if level else "Near"
		model.mesh = kit.build(_materials)
		model.visibility_range_begin = 350.0 if level else 0.0
		model.visibility_range_end = 5000.0 if level else 350.0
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


## The piers stand on the ground, so the squares below the bridge are needed.
func _load_ground(place: Vector3) -> void:
	var square := Vector2i((Vector2(place.x, place.z) / 2048.0).floor())
	if _terrain.data.has_region(square):
		return
	var file := DATA + "terrain/" + Terrain3DUtil.location_to_filename(square)
	if ResourceLoader.exists(file):
		_terrain.data.add_region(load(file), false)
