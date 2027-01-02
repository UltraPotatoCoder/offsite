extends "res://modules/world/build/build_bridges.gd"
## Builds a bridge wherever a paved road of the island crosses water, in the same style as in
## modules/world. Run it after build_map.gd. It also works without a graphics card:
##
##   godot --headless --path . --script res://modules/big_map/build/build_bridges.gd

const DATA := "res://modules/big_map/data/"
## Long bridges are made of pieces, so that only the near ones show their detail.
const PIECE := 192.0
## The bottom of the open sea, which has no squares of ground.
const SEA_BED := -34.0

## Every paved road, and where other roads join the bridge that is being built.
var _roads: Array[Dictionary] = []
var _joining := PackedVector3Array()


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
	var built: Array[Curve3D] = []
	_roads = paths.roads.filter(func(road: Dictionary) -> bool: return road["paved"])
	for road in _roads:
		var points: PackedVector3Array = road["points"]
		var first := -1
		for i in points.size():
			if road["bridge"][i] == 1 and first < 0:
				first = i
			elif first >= 0 and (road["bridge"][i] == 0 or i == points.size() - 1):
				var middle := points[(first + i) / 2]
				var known := false
				for other in built:
					known = known or other.get_closest_point(middle).distance_to(middle) < 8.0
				if not known: # two roads can share a bridge
					built.append(_long_bridge(all, points.slice(maxi(first - 1, 0), i + 1), built.size() + 1))
				first = -1
	var scene := PackedScene.new()
	scene.pack(all)
	ResourceSaver.save(scene, DATA + "bridges.scn", ResourceSaver.FLAG_COMPRESS)
	print("%d bridges, in %d pieces" % [built.size(), all.get_child_count()])
	quit()


func _long_bridge(all: Node3D, points: PackedVector3Array, number: int) -> Curve3D:
	var curve := Curve3D.new()
	for i in points.size():
		_load_ground(points[i])
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var reach_in := points[i].distance_to(points[maxi(i - 1, 0)]) / 3.0
		var reach_out := points[i].distance_to(points[mini(i + 1, points.size() - 1)]) / 3.0
		curve.add_point(points[i], -along * reach_in, along * reach_out)
	_find_joining(curve)
	var long := curve.get_baked_length()
	var pieces := maxi(ceili(long / PIECE), 1)
	for piece in pieces:
		_bridge_piece(all, curve, long * piece / pieces, long * (piece + 1) / pieces, number, piece)
	return curve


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
				if _is_joined((line[i] + line[i + 1]) / 2.0 + sides[i] * side * HALF_WIDE + origin):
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


## Finds the points of other roads that come onto a bridge, where a railing would block them.
func _find_joining(curve: Curve3D) -> void:
	const SAME_ROAD := 2.0
	_joining.clear()
	var box := AABB(curve.get_point_position(0), Vector3.ZERO)
	for i in curve.point_count:
		box = box.expand(curve.get_point_position(i))
	box = box.grow(20.0)
	for road in _roads:
		var points: PackedVector3Array = road["points"]
		for i in points.size() - 1:
			if not box.has_point(points[i]):
				continue
			for part in 4:
				var place := points[i].lerp(points[i + 1], part / 4.0)
				if curve.get_closest_point(place).distance_to(place) > SAME_ROAD:
					_joining.append(place)


func _is_joined(place: Vector3) -> bool:
	for other in _joining:
		if other.distance_to(place) < HALF_WIDE + 1.0:
			return true
	return false


## Two legs below a joint. Tall ones are thicker, and have beams between them.
func _pier(kit: Kit, body: StaticBody3D, top: Vector3, side: Vector3, origin: Vector3, level: int) -> void:
	var turn := Basis.looking_at(side.cross(Vector3.UP))
	kit.box("concrete", Transform3D(turn, top + Vector3.DOWN * 2.3), Vector3(HALF_WIDE * 2.0 - 0.8, 1.0, 1.7), CONCRETE, 0.12)
	var lowest := INF
	var wide := 1.5
	for lean: float in [-1.0, 1.0]:
		var at := top + side * lean * 2.9
		var ground := _terrain.data.get_height(at + origin)
		if is_nan(ground):
			ground = SEA_BED
		ground -= origin.y + 2.0
		lowest = minf(lowest, ground)
		var tall := maxf(at.y - 2.8 - ground, 1.0)
		wide = clampf(1.0 + tall / 35.0, 1.5, 3.2)
		var place := Transform3D(turn, Vector3(at.x, ground + tall / 2.0, at.z))
		var size := Vector3(wide, tall, wide)
		kit.box("concrete", place, size, CONCRETE.darkened(0.05), 0.18)
		if level == 0:
			var shape := BoxShape3D.new()
			shape.size = size
			var solid := CollisionShape3D.new()
			solid.name = "Pier%d" % (body.get_child_count() + 1)
			solid.shape = shape
			solid.transform = place
			body.add_child(solid)
	var beam := top.y - 18.0
	while beam > lowest + 12.0:
		kit.box("concrete", Transform3D(turn, Vector3(top.x, beam, top.z)), Vector3(5.8, 1.2, wide * 0.7), CONCRETE.darkened(0.08), 0.12)
		beam -= 16.0


## The piers stand on the ground, so the squares below the bridge are needed.
func _load_ground(place: Vector3) -> void:
	var square := Vector2i((Vector2(place.x, place.z) / 2048.0).floor())
	if _terrain.data.has_region(square):
		return
	var file := DATA + "terrain/" + Terrain3DUtil.location_to_filename(square)
	if ResourceLoader.exists(file):
		_terrain.data.add_region(load(file), false)
