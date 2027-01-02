extends SceneTree
## Puts the ruins and the places to search on the map and saves them as scenes that can be edited by hand:
## home_valley.tscn and city.tscn. Running this again overwrites both, so once they have
## been changed by hand, change them by hand only.
##
##   godot --path . --script res://modules/places/build/build_places.gd

const Layout := preload("res://modules/world/build/layout.gd")
## Where a structure can be, and the first one that has it counts. Buildings with everything
## in them come first, then things to search, and then plain models.
const FOLDERS: Array[String] = ["res://modules/places/", "res://modules/places/containers/", "res://modules/art/structures/"]
const LOOT := "res://modules/places/loot/%s.tres"
const OUTPUT := "res://modules/places/"
const SPAN := 32.0 # length of one piece of overpass

var _terrain: Terrain3D
var _paths: MapPaths
var _random := RandomNumberGenerator.new()
var _place: Node3D
var _counts := {}


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	_terrain = Terrain3D.new()
	_terrain.vertex_spacing = 2.0
	root.add_child(_terrain)
	var camera := Camera3D.new()
	root.add_child(camera)
	_terrain.set_camera(camera)
	_terrain.data_directory = "res://modules/world/data/terrain"
	await process_frame
	_paths = load("res://modules/world/data/paths.res")

	_start("HomeValley", 11)
	_home_valley()
	_save("home_valley")
	_start("City", 12)
	_city()
	_save("city")
	quit()


func _start(place_name: String, random_seed: int) -> void:
	_place = Node3D.new()
	_place.name = place_name
	_random.seed = random_seed
	_counts.clear()


func _save(file: String) -> void:
	var scene := PackedScene.new()
	scene.pack(_place)
	ResourceSaver.save(scene, OUTPUT + file + ".tscn")
	print("%s: %d things" % [file, _place.get_child_count()])
	_place.free()


## Adds a structure. "turn" is in degrees: 0 faces south, 90 faces east. "lift" is the
## height over the ground, "tilt" lets it lie on the slope below it.
func _add(what: String, at: Vector2, turn := 0.0, lift := 0.0, tilt := false, size := 1.0) -> Node3D:
	return _add_at(what, Vector3(at.x, _ground(at) + lift, at.y), turn, tilt, size)


func _add_at(what: String, at: Vector3, turn := 0.0, tilt := false, size := 1.0) -> Node3D:
	var folder: String = FOLDERS.filter(func(one: String) -> bool: return ResourceLoader.exists(one + what + ".tscn"))[0]
	# Only what differs from its own scene is saved this way.
	var thing: Node3D = load(folder + what + ".tscn").instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_counts[what] = _counts.get(what, 0) + 1
	thing.name = "%s%d" % [what.to_pascal_case(), _counts[what]]
	var basis := Basis(Vector3.UP, deg_to_rad(turn))
	if tilt:
		var normal := _normal(Vector2(at.x, at.z))
		var axis := Vector3.UP.cross(normal)
		if axis.length() > 0.001:
			basis = Basis(axis.normalized(), Vector3.UP.angle_to(normal)) * basis
	thing.transform = Transform3D(basis.scaled(Vector3.ONE * size), at)
	_place.add_child(thing)
	thing.owner = _place
	return thing


## A building with a floor. It stands on the highest ground below it, and its foundation fills
## the rest. "size" is its width and depth.
func _add_building(what: String, at: Vector2, turn: float, size: Vector2) -> Node3D:
	var high := -INF
	for x in range(-4, 5):
		for z in range(-4, 5):
			high = maxf(high, _ground(at + (Vector2(x, z) / 8.0 * size).rotated(-deg_to_rad(turn))))
	return _add_at(what, Vector3(at.x, high, at.y), turn)


## Something to search, with another list of loot than it usually has.
func _add_loot(what: String, loot: String, at: Vector2, turn := 0.0, lift := 0.0) -> void:
	(_add(what, at, turn, lift, lift == 0.0) as Node as LootContainer).loot = load(LOOT % loot)


## Pieces of fence from one point to another, each following the ground.
func _fence(from: Vector2, to: Vector2, missing: Array[int] = []) -> void:
	const LONG := 3.0
	var way := from.direction_to(to)
	for i in int(from.distance_to(to) / LONG):
		if i in missing:
			continue
		var at := from + way * (i + 0.5) * LONG
		var piece := _add("fence", at, -rad_to_deg(way.angle()))
		piece.rotate_object_local(Vector3.BACK, atan2(_ground(at + way * LONG / 2.0) - _ground(at - way * LONG / 2.0), LONG))


func _ground(at: Vector2) -> float:
	return _terrain.data.get_height(Vector3(at.x, 0.0, at.y))


func _normal(at: Vector2) -> Vector3:
	return Vector3(_ground(at - Vector2(1, 0)) - _ground(at + Vector2(1, 0)), 2.0,
			_ground(at - Vector2(0, 1)) - _ground(at + Vector2(0, 1))).normalized()


# ---------------------------------------------------------------- home valley

func _home_valley() -> void:
	# The fuel station, open to the highway in the south.
	_add("fuel_station", Vector2(74, 598))
	_add("water_tower", Vector2(118, 574))
	for spot: Vector2 in [Vector2(90.5, 601), Vector2(91.3, 602.2), Vector2(60.6, 595.2), Vector2(89.9, 603.1)]:
		_add("barrel", spot, _random.randf() * 360.0)
	_add("car", Vector2(98, 606), 118.0, 0.0, true)
	_add("van", Vector2(104, 598), 64.0, 0.0, true)
	_add("car", Vector2(48, 612), 205.0, 0.0, true)
	_add("rock_wall", Vector2(140, 578), 158.0, -1.0)
	_add("rock_wall", Vector2(163, 566), 145.0, -1.0, false, 1.15)
	_add("lamp_post", Vector2(52, 621), 90.0)
	_add("lamp_post", Vector2(98, 618), 90.0)
	# Wrecks along the highway.
	for wreck: Array in [
		["bus", Vector2(-60, 646), 97.0], ["car", Vector2(-112, 655), 60.0], ["car", Vector2(150, 632), 86.0],
		["van", Vector2(214, 641), 255.0], ["car", Vector2(300, 640), 100.0], ["bus", Vector2(-330, 700), 84.0],
	]:
		_add(wreck[0], wreck[1], wreck[2], 0.0, true)
	# Flat rocks on the start hill and beside the station and the river.
	for spot: Array in [
		[-110, 476, 1.5], [-102, 499, 1.2], [-114, 489, 1.7], [-92, 464, 1.1], [-80, 502, 1.0], [38, 588, 1.1], [112, 612, 1.2],
		[-376, 470, 1.5], [-386, 540, 1.3], [-300, 505, 1.2], [20, 520, 1.4],
	]:
		_add("flat_rocks", Vector2(spot[0], spot[1]), _random.randf() * 360.0, 0.05, true, spot[2])
	_add("rock_wall", Vector2(-352, 420), 100.0, -1.5, false, 0.9)
	_first_places()
	_overpass()
	_add("ferris_wheel", Vector2(-545, 522), 92.0, 0.6)


## What you can search near the start, next to the fuel station.
func _first_places() -> void:
	# Left behind below the water tower.
	_add_loot("workbench", "water_tower", Vector2(121.5, 577.5), 20.0)
	_add_loot("crate", "water_tower", Vector2(114.0, 578.4), 35.0)
	_add_loot("crate", "water_tower", Vector2(113.2, 576.9), -12.0)
	# A house across the highway, with its front to the road.
	_add_building("house", Vector2(160, 660), 180.0, Vector2(12.3, 8.3))
	_add("car", Vector2(147, 651), 170.0, 0.0, true)
	_add_loot("crate", "workshop", Vector2(168.0, 657.5), 80.0)
	_fence(Vector2(139, 644), Vector2(154, 644), [2])
	_fence(Vector2(163, 644), Vector2(181, 645), [4])
	# A farm beside the dirt track, with its big door to the track.
	var barn := Vector2(378, 458)
	_add_building("barn", barn, -45.0, Vector2(10.3, 15.3))
	_add("silo", Vector2(390, 462))
	_add("tractor", Vector2(361, 462), 200.0, 0.0, true)
	_add_loot("crate", "farm", Vector2(383.6, 469.6), 20.0)
	for bale: Vector3 in [Vector3(367, 454, 10), Vector3(366.2, 455.6, 75), Vector3(388, 470, 40)]:
		_add("hay_bale", Vector2(bale.x, bale.y), bale.z, 0.0, true)
	_fence(Vector2(347, 468), Vector2(357, 479))
	_fence(Vector2(364, 486), Vector2(384, 499), [4])
	_fence(Vector2(347, 468), Vector2(352, 444), [3])
	# A lorry that left the highway on its way to the city, and who came after it. One lane is free.
	var lorry := Vector2(-569.1, 716.6)
	var body := _add("truck", lorry, 80.0, 0.0, true)
	for crate: Vector3 in [Vector3(-0.6, -0.9, 4), Vector3(0.55, -0.7, -8), Vector3(-0.5, 1.6, 30)]:
		var inside := _add_at("crate", body.transform * Vector3(crate.x, 0.9, crate.y), 80.0 + crate.z)
		inside.basis = body.basis * Basis(Vector3.UP, deg_to_rad(crate.z))
	_add("crate", Vector2(-558.6, 711.4), 25.0, 0.0, true)
	_add("crate", Vector2(-559.2, 714.2), 70.0, 0.0, true)
	_add("car", Vector2(-553.0, 710.0), 104.0, 0.0, true)
	_add("van", Vector2(-584.5, 741.0), 150.0, 0.0, true)
	_add("barrel", Vector2(-562.5, 711.9), 0.0)


## An old motorway on stilts that broke over the river, with buses still on it.
func _overpass() -> void:
	var from := Vector2(-748, 436)
	var way := Vector2(1.0, 0.16).normalized()
	var road := 48.0
	var turn := -rad_to_deg(way.angle())
	# A ramp leads up to it from the west.
	const STEEP := 0.13
	for i in range(1, 9):
		var end := road - (i - 1) * SPAN * STEEP
		var at := from - way * SPAN * i
		var piece := _add_at("viaduct_span", Vector3(at.x, end - SPAN * STEEP, at.y), turn)
		piece.rotate_object_local(Vector3.BACK, atan(STEEP))
		if end - SPAN * STEEP < _ground(at) + 0.3:
			break
		_add_at("viaduct_pier", Vector3(at.x, end - SPAN * STEEP, at.y), turn)
	var river := 0
	for i in 15:
		var at := from + way * SPAN * i
		var gone := i == 10 # fell into the river
		if i in [9]:
			_add_at("viaduct_broken", Vector3(at.x, road, at.y), turn)
			river = i
		elif i in [11]:
			var far := at + way * SPAN
			_add_at("viaduct_broken", Vector3(far.x, road, far.y), turn + 180.0)
		elif i < 13 and not gone:
			_add_at("viaduct_span", Vector3(at.x, road, at.y), turn)
		if i < 14 and road - _ground(at) > 4.0 and i != 11:
			_add_at("viaduct_pier", Vector3(at.x, road, at.y), turn)
	# The far end hangs over the valley and then stops as well.
	var last := from + way * SPAN * 13
	_add_at("viaduct_broken", Vector3(last.x, road, last.y), turn)
	# The fallen piece lies half in the water.
	var fallen := from + way * (SPAN * (river + 1) - 4.0)
	var slab := _add_at("viaduct_broken", Vector3(fallen.x, _ground(fallen) + 5.5, fallen.y), turn + 14.0)
	slab.rotate_object_local(Vector3.BACK, -0.30)
	slab.rotate_object_local(Vector3.RIGHT, 0.12)
	for wreck: Array in [["bus", 7.6, -2.4, 84.0], ["bus", 8.7, -2.8, 91.0], ["car", 6.2, 2.0, 70.0], ["car", 12.3, -1.5, 100.0], ["van", 4.1, -2.6, 86.0]]:
		var side := way.orthogonal() * float(wreck[2])
		var at: Vector2 = from + way * SPAN * float(wreck[1]) + side
		_add_at(wreck[0], Vector3(at.x, road, at.y), turn + float(wreck[3]))


# ---------------------------------------------------------------- city

func _city() -> void:
	var turn := rad_to_deg(Layout.CITY_TURN)
	_add("spire", Layout.CITY + Vector2(65, 50).rotated(-Layout.CITY_TURN), turn, -0.6)
	for lot in Layout.city_lots():
		var at: Vector2 = lot["at"]
		if at.distance_to(Layout.CITY + Vector2(65, 50).rotated(-Layout.CITY_TURN)) < 62.0 or _road_gap(at) < 32.0:
			continue
		var centre: float = lot["centre"]
		var pick: float = lot["chance"]
		var what := "shop"
		if centre > 0.45 and pick < 0.16:
			what = "tower"
		elif centre > 0.25 and pick < 0.34:
			what = "ruined_tower"
		elif centre > 0.18 and pick < 0.62:
			what = "office"
		elif pick < 0.42:
			what = "long_flats"
		elif pick < 0.80:
			what = "flats"
		_add(what, at, turn + 180.0 * _random.randi_range(0, 1), _lowest(at) - _ground(at) - 0.3)
	for ruin in Layout.OUTSKIRTS:
		var at: Vector2 = ruin["at"]
		if _road_gap(at) > 26.0:
			_add(ruin["what"], at, turn + 90.0 * _random.randi_range(0, 3), _lowest(at) - _ground(at) - 0.3)
	_streets(turn)


func _streets(turn: float) -> void:
	var reach := ceili(Layout.CITY_REACH / 100.0)
	for x in range(-reach, reach + 1):
		for z in range(-reach, reach + 1):
			var corner := Vector2(x, z) * Layout.CITY_BLOCK
			if corner.length() > Layout.CITY_REACH * 0.92:
				continue
			if _random.randf() < 0.55:
				_add("traffic_light", _city_place(corner + Vector2(7.5, 7.5)), turn + 180.0)
			if _random.randf() < 0.6:
				_add("lamp_post", _city_place(corner + Vector2(7.0, 38.0)), turn + 180.0)
			# Wrecks left on both streets that start here.
			for street in 2:
				for i in _random.randi_range(0, 3):
					var along := _random.randf_range(12.0, 88.0)
					var side := _random.randf_range(-3.6, 3.6)
					var spot := corner + (Vector2(along, side) if street == 0 else Vector2(side, along))
					var pick := _random.randf()
					var what := "car" if pick < 0.62 else ("van" if pick < 0.84 else "bus")
					_add(what, _city_place(spot), turn + (90.0 if street == 0 else 0.0) + _random.randf_range(-22.0, 22.0), 0.0, true)
	# Banners at the city's east gate.
	for spot: Vector2 in [Vector2(-1500, 975)]:
		var banner := _add("banner", spot, turn, 20.0)
		banner.position += banner.basis.z * 1.0


func _city_place(grid: Vector2) -> Vector2:
	return Layout.CITY + grid.rotated(-Layout.CITY_TURN)


## Metres to the middle of the nearest road.
func _road_gap(at: Vector2) -> float:
	var gap := INF
	for road in _paths.roads:
		var points: PackedVector3Array = road["points"]
		for i in range(0, points.size(), 2):
			gap = minf(gap, Vector2(points[i].x, points[i].z).distance_to(at))
	return gap


## The lowest ground under a building.
func _lowest(at: Vector2) -> float:
	var low := INF
	for x: float in [-16.0, 0.0, 16.0]:
		for z: float in [-10.0, 0.0, 10.0]:
			low = minf(low, _ground(at + Vector2(x, z).rotated(-Layout.CITY_TURN)))
	return low
