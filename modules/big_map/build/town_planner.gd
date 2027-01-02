extends RefCounted
## Lays out the towns once the main roads are there: streets for the three cities, and plots
## with a building beside every street and along the main road of every village. Nothing here
## is drawn by hand, so change a rule or a number and build the map again.

## What can stand on a plot: how wide and deep it is, and how far it stands off the street.
## "middle" is where the middle of the building is from its own origin. Every building looks
## at the street with its +z side.
const BUILDINGS: Dictionary[String, Dictionary] = {
	"tower": { "size": Vector2(30, 30), "back": 5.0 },
	"ruined_tower": { "size": Vector2(26, 26), "back": 5.0 },
	"office": { "size": Vector2(30, 26), "back": 4.0 },
	"flats": { "size": Vector2(26, 22), "back": 4.0 },
	"long_flats": { "size": Vector2(42, 18), "back": 5.0 },
	"shop": { "size": Vector2(22, 18), "back": 3.0 },
	"house": { "size": Vector2(15, 13), "back": 7.0 },
	"barn": { "size": Vector2(13, 24), "back": 12.0 },
	"small_station": { "size": Vector2(24, 25), "back": 5.0, "middle": Vector2(0, -5.5) },
	"big_station": { "size": Vector2(36, 27), "back": 5.0 },
	"workshop": { "size": Vector2(32, 28), "back": 5.0 },
	"supermarket": { "size": Vector2(30, 37), "back": 6.0 },
	"police_station": { "size": Vector2(25, 30), "back": 5.0 },
}
## How often each building turns up in a city, from the middle outwards, and in a village.
const CITY_RINGS: Array[Dictionary] = [
	{ "until": 260.0, "free": 0.15, "mix": { "office": 5, "flats": 4, "shop": 4, "ruined_tower": 1, "tower": 1 } },
	{ "until": 560.0, "free": 0.55, "mix": { "flats": 4, "long_flats": 4, "shop": 3, "office": 1, "house": 3 } },
	{ "until": 2000.0, "free": 0.78, "mix": { "house": 12, "long_flats": 1, "shop": 1 } },
]
const VILLAGE_MIX := { "house": 9, "barn": 2, "shop": 1 }
## The buildings that a city has a fixed number of, and how far from its middle they can be.
const CITY_NEEDS: Array[Dictionary] = [
	{ "what": "police_station", "from": 120.0, "until": 420.0 },
	{ "what": "supermarket", "from": 150.0, "until": 500.0 },
	{ "what": "supermarket", "from": 450.0, "until": 900.0 },
	{ "what": "workshop", "from": 300.0, "until": 900.0 },
	{ "what": "workshop", "from": 450.0, "until": 1000.0 },
	{ "what": "big_station", "from": 350.0, "until": 900.0, "main": true },
	{ "what": "small_station", "from": 500.0, "until": 1100.0, "main": true },
]
const MOST_TOWERS := 3
## Parks and empty ground: the higher, the less of it there is. 1 is none.
const PARKS := 0.2

const STREET_HALF_WIDTH := 4.0
const STEEPEST_STREET := 0.08
const CITY_REACH := 1050.0
const VILLAGE_REACH := 230.0
const CELL := 32.0

## These ask the map: Vector2 -> float, Vector2 -> bool.
var ground_at: Callable
var is_dry: Callable
var is_city: Callable
var roads: Array[Dictionary] = []

## What comes out. Streets look like roads, with "street" as well. Plots are { "what": String,
## "at": Vector3, "turn": float, "middle": Vector2, "size": Vector2, "town": String }.
var streets: Array[Dictionary] = []
var plots: Array[Dictionary] = []
## Cars, lamp posts and the like: { "what": String, "at": Vector3, "turn": float }.
var things: Array[Dictionary] = []

var _random := RandomNumberGenerator.new()
var _bends := FastNoiseLite.new()
## Points on roads and streets by square: x, z, half width.
var _road_points: Dictionary[Vector2i, PackedVector3Array] = {}
var _plots_in: Dictionary[Vector2i, Array] = {}
## Points of the paved main roads by square: at, height, way, bridge.
var _main_in: Dictionary[Vector2i, Array] = {}
## Pieces of main road in the city that is being laid out: two ends, and 1 on a bridge.
var _pieces: Array[Array] = []
var _nodes: Array[Dictionary] = []
var _links: Array[Vector2i] = []


func plan(towns: Array[Dictionary]) -> void:
	_bends.frequency = 1.0 / 700.0
	for road in roads:
		_remember_road(road["points"], road["width"])
		if road["paved"]:
			_remember_main_road(road)
	for town in towns:
		_random.seed = hash(town["name"])
		if town["size"] >= 3:
			_city(town)
		else:
			_village(town)


# ---------------------------------------------------------------- cities

func _city(town: Dictionary) -> void:
	var at: Vector2 = town["at"]
	_street_grid(at)
	_level_streets()
	var first := streets.size()
	_save_streets(town["name"])
	var fronts: Array[Dictionary] = []
	for road in roads:
		fronts.append_array(_fronts(road, at, CITY_REACH, true))
	for i in range(first, streets.size()):
		fronts.append_array(_fronts(streets[i], at, CITY_REACH, false))
	_shuffle(fronts)
	# First what every city needs, so that there is still room for it.
	for need in CITY_NEEDS:
		for front in fronts:
			var far: float = front["at"].distance_to(at)
			if far < need["from"] or far > need["until"] or need.get("main", false) != front["main"]:
				continue
			if _place(need["what"], front, town["name"]):
				break
	var towers := 0
	for front in fronts:
		var far: float = front["at"].distance_to(at)
		for ring in CITY_RINGS:
			if far > ring["until"]:
				continue
			var is_park := _bends.get_noise_2dv(front["at"] * 2.2 + Vector2(5000, 0)) > PARKS and far > 120.0
			if _random.randf() > ring["free"] and not is_park:
				var what := _pick(ring["mix"])
				if what.ends_with("tower"):
					towers += 1
					if towers > MOST_TOWERS:
						what = "office"
				# Try something smaller where the first choice does not fit.
				for other: String in [what, "shop", "house"]:
					if _place(other, front, town["name"]):
						break
			break
	for i in range(first, streets.size()):
		_line_with_things(streets[i], at)


## Streets cross each other about every 90 m in the middle and less often further out. They
## bend a little, stop at water and steep ground, and meet the main roads.
func _street_grid(at: Vector2) -> void:
	_nodes.clear()
	_links.clear()
	_pieces.clear()
	for road in roads:
		var points: PackedVector3Array = road["points"]
		for i in points.size() - 1:
			if Vector2(points[i].x, points[i].z).distance_to(at) < CITY_REACH + 250.0:
				_pieces.append([points[i], points[i + 1], road["bridge"][i] == 1])
	var turn := _main_way(at).angle()
	var lines: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
	for axis in 2:
		for way: float in [-1.0, 1.0]:
			var offset := 45.0 if way > 0.0 else -45.0
			while absf(offset) < CITY_REACH:
				lines[axis].append(offset)
				offset += way * (lerpf(88.0, 230.0, pow(absf(offset) / CITY_REACH, 0.8)) + _random.randf_range(-12.0, 16.0))
		lines[axis].sort()
	var numbers := {}
	for i in lines[0].size():
		for j in lines[1].size():
			var place := Vector2(lines[0][i], lines[1][j]).rotated(turn)
			place += at + 46.0 * Vector2(_bends.get_noise_2dv(at + place), _bends.get_noise_2dv(place - at + Vector2(900, 0)))
			if not _can_build(place):
				continue
			var node := { "at": place, "height": ground_at.call(place), "pinned": false }
			var road := _main_road_near(place, 30.0)
			if not road.is_empty():
				node = { "at": road["at"], "height": road["height"], "pinned": true }
			numbers[Vector2i(i, j)] = _nodes.size()
			_nodes.append(node)
	for place: Vector2i in numbers:
		for way: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if not numbers.has(place + way):
				continue
			var far: float = _nodes[numbers[place]]["at"].distance_to(at) / CITY_REACH
			if _random.randf() < lerpf(0.02, 0.24, far):
				continue
			_link(numbers[place], numbers[place + way])
	_drop_loose_ends()


func _can_build(place: Vector2) -> bool:
	if not is_city.call(place) or not is_dry.call(place):
		return false
	for around: Vector2 in [Vector2(45, 0), Vector2(-45, 0), Vector2(0, 45), Vector2(0, -45)]:
		if ground_at.call(place + around) < 1.5:
			return false
	return true


## Joins two crossings, with a new crossing wherever a main road is between them.
func _link(from: int, to: int) -> void:
	var a: Vector2 = _nodes[from]["at"]
	var b: Vector2 = _nodes[to]["at"]
	var long := a.distance_to(b)
	if long < 24.0:
		return
	var beside := 0
	for step in range(1, int(long / 12.0)):
		var place := a.lerp(b, step * 12.0 / long)
		if not is_dry.call(place):
			return
		var near := _main_road_near(place, 22.0)
		if not near.is_empty() and absf(near["way"].dot((b - a) / long)) > 0.8:
			beside += 1
	if beside > 2: # it would run right beside the main road
		return
	var crossings: Array[Dictionary] = []
	for piece in _pieces:
		var c := Vector2(piece[0].x, piece[0].z)
		if c.distance_squared_to(a) > 90000.0:
			continue
		var hit: Variant = Geometry2D.segment_intersects_segment(a, b, c, Vector2(piece[1].x, piece[1].z))
		if hit != null and hit.distance_to(a) > 8.0 and hit.distance_to(b) > 8.0:
			if piece[2]:
				return
			crossings.append({ "at": hit, "height": piece[0].y, "pinned": true })
	crossings.sort_custom(func(one: Dictionary, other: Dictionary) -> bool:
		return one["at"].distance_to(a) < other["at"].distance_to(a))
	var last := from
	for crossing in crossings:
		_links.append(Vector2i(last, _nodes.size()))
		last = _nodes.size()
		_nodes.append(crossing)
	_links.append(Vector2i(last, to))


## Keeps only streets that somebody on a main road can get to.
func _drop_loose_ends() -> void:
	var reached := {}
	for i in _nodes.size():
		if _nodes[i]["pinned"]:
			reached[i] = true
	var growing := true
	while growing:
		growing = false
		for link in _links:
			if reached.has(link.x) != reached.has(link.y):
				reached[link.x] = true
				reached[link.y] = true
				growing = true
	_links = _links.filter(func(link: Vector2i) -> bool: return reached.has(link.x))


## Gives the crossings heights that follow the ground without a steep street.
func _level_streets() -> void:
	const HOLD := 0.5
	var near: Dictionary[int, PackedInt32Array] = {}
	for link in _links:
		for end: Vector2i in [link, Vector2i(link.y, link.x)]:
			var others: PackedInt32Array = near.get(end.x, PackedInt32Array())
			others.append(end.y)
			near[end.x] = others
	var ground := _nodes.map(func(node: Dictionary) -> float: return ground_at.call(node["at"]))
	for pass_ in 60:
		for i: int in near:
			if _nodes[i]["pinned"]:
				continue
			var sum: float = HOLD * ground[i]
			for other in near[i]:
				sum += _nodes[other]["height"]
			_nodes[i]["height"] = sum / (near[i].size() + HOLD)
	for pass_ in 80:
		for link in _links:
			var a := _nodes[link.x]
			var b := _nodes[link.y]
			var most: float = STEEPEST_STREET * a["at"].distance_to(b["at"])
			var gap: float = b["height"] - a["height"]
			var over := absf(gap) - most
			if over <= 0.0 or (a["pinned"] and b["pinned"]):
				continue
			var share := 0.5 if not a["pinned"] and not b["pinned"] else 1.0
			if not a["pinned"]:
				a["height"] += signf(gap) * over * share
			if not b["pinned"]:
				b["height"] -= signf(gap) * over * share


func _save_streets(town: String) -> void:
	for link in _links:
		var points := PackedVector3Array()
		for end: int in [link.x, link.y]:
			var place: Vector2 = _nodes[end]["at"]
			points.append(Vector3(place.x, _nodes[end]["height"], place.y))
		streets.append({
			"name": town + " streets", "paved": true, "street": true, "points": points,
			"bridge": PackedByteArray([0, 0]), "width": STREET_HALF_WIDTH,
		})
		_remember_road(points, STREET_HALF_WIDTH)


# ---------------------------------------------------------------- villages

## A village is a row of houses on both sides of its road, and one or two short lanes.
func _village(town: Dictionary) -> void:
	var at: Vector2 = town["at"]
	var near := _main_road_near(at, 400.0)
	if near.is_empty():
		return
	at = near["at"]
	var first := streets.size()
	for lane in _random.randi_range(1, 2):
		_lane(at, town["name"])
	var fronts: Array[Dictionary] = []
	for road in roads:
		if road["paved"]:
			fronts.append_array(_fronts(road, at, VILLAGE_REACH, true))
	for i in range(first, streets.size()):
		fronts.append_array(_fronts(streets[i], at, VILLAGE_REACH * 1.5, false))
	_shuffle(fronts)
	var needs: Array[String] = ["shop"]
	if _random.randf() < 0.6:
		needs.append("small_station")
	if _random.randf() < 0.35:
		needs.append("workshop")
	for what in needs:
		for front in fronts:
			if (front["main"] or what == "shop") and _place(what, front, town["name"]):
				break
	for front in fronts:
		var far: float = front["at"].distance_to(at) / VILLAGE_REACH
		if _random.randf() > 0.25 + 0.45 * far:
			_place(_pick(VILLAGE_MIX), front, town["name"])


## A short street off the main road, if there is good ground for one.
func _lane(at: Vector2, town: String) -> void:
	for try in 14:
		var start := _main_road_near(at + Vector2.from_angle(_random.randf() * TAU) * _random.randf_range(20.0, 130.0), 140.0)
		if start.is_empty() or start["bridge"]:
			continue
		var way: Vector2 = start["way"].orthogonal() * (1.0 if _random.randf() < 0.5 else -1.0)
		var points := PackedVector3Array([Vector3(start["at"].x, start["height"], start["at"].y)])
		var place: Vector2 = start["at"]
		var height: float = start["height"]
		var bend := _random.randf_range(-0.16, 0.16)
		for step in _random.randi_range(4, 7):
			way = way.rotated(bend)
			place += way * 30.0
			var beside := _main_road_near(place, 45.0)
			if not is_dry.call(place) or ground_at.call(place) < 2.5 or (step > 1 and not beside.is_empty()):
				points.clear()
				break
			height = clampf(ground_at.call(place), height - 30.0 * STEEPEST_STREET, height + 30.0 * STEEPEST_STREET)
			if absf(height - ground_at.call(place)) > 5.0:
				points.clear()
				break
			points.append(Vector3(place.x, height, place.y))
		if points.size() < 5:
			continue
		var bridge := PackedByteArray()
		bridge.resize(points.size())
		streets.append({ "name": town + " streets", "paved": true, "street": true, "points": points, "bridge": bridge,
				"width": STREET_HALF_WIDTH })
		_remember_road(points, STREET_HALF_WIDTH)
		return


# ---------------------------------------------------------------- plots

## Places beside a road where a building could stand, a few metres apart, on both sides.
func _fronts(road: Dictionary, at: Vector2, reach: float, main: bool) -> Array[Dictionary]:
	const EVERY := 9.0
	var found: Array[Dictionary] = []
	var points: PackedVector3Array = road["points"]
	var left_over := EVERY
	for i in points.size() - 1:
		var a := Vector2(points[i].x, points[i].z)
		var b := Vector2(points[i + 1].x, points[i + 1].z)
		var long := a.distance_to(b)
		if long < 0.1 or minf(a.distance_to(at), b.distance_to(at)) > reach + 200.0 or road["bridge"][i] == 1:
			continue
		var along := left_over
		while along < long:
			var place := a.lerp(b, along / long)
			if place.distance_to(at) < reach:
				for side: float in [-1.0, 1.0]:
					found.append({
						"at": place, "height": lerpf(points[i].y, points[i + 1].y, along / long), "main": main,
						"out": ((b - a) / long).orthogonal() * side, "width": road["width"],
					})
			along += EVERY
		left_over = along - long
	return found


## Puts a building at a front if there is room for it.
func _place(what: String, front: Dictionary, town: String) -> bool:
	# Not beside a bank that leads up to a bridge.
	if absf(front["height"] - ground_at.call(front["at"])) > 3.0:
		return false
	var kind := BUILDINGS[what]
	var size: Vector2 = kind["size"]
	var out: Vector2 = front["out"]
	var middle: Vector2 = front["at"] + out * (front["width"] + kind["back"] + size.y / 2.0)
	var turn := atan2(-out.x, -out.y) # its front, +z, looks back at the street
	var plot := { "what": what, "size": size, "middle": middle, "turn": turn, "town": town }
	var low := INF
	var high := -INF
	for x: float in [-0.5, 0.0, 0.5]:
		for z: float in [-0.5, 0.0, 0.5]:
			var corner := middle + _turned(Vector2(x, z) * (size + Vector2(6, 6)), turn)
			if not is_dry.call(corner):
				return false
			var ground: float = ground_at.call(corner)
			low = minf(low, ground)
			high = maxf(high, ground)
	if low < 2.0 or high - low > 9.0 or maxf(high - front["height"], front["height"] - low) > 7.0:
		return false
	if _is_on_road(plot) or _is_on_plot(plot):
		return false
	var origin := middle - _turned(kind.get("middle", Vector2.ZERO), turn)
	plot["at"] = Vector3(origin.x, front["height"] + 0.1, origin.y)
	plots.append(plot)
	var square := Vector2i((middle / CELL).floor())
	if not _plots_in.has(square):
		_plots_in[square] = []
	_plots_in[square].append(plot)
	return true


func _turned(place: Vector2, turn: float) -> Vector2:
	var moved := Basis(Vector3.UP, turn) * Vector3(place.x, 0.0, place.y)
	return Vector2(moved.x, moved.z)


func _is_on_road(plot: Dictionary) -> bool:
	const SPACE := 2.0
	var half: Vector2 = plot["size"] / 2.0
	var square := Vector2i((plot["middle"] / CELL).floor())
	for x in range(-2, 3):
		for z in range(-2, 3):
			for point in _road_points.get(square + Vector2i(x, z), PackedVector3Array()):
				var local := _turned(Vector2(point.x, point.y) - plot["middle"], -plot["turn"])
				if (local.abs() - half).max(Vector2.ZERO).length() < point.z + SPACE:
					return true
	return false


func _is_on_plot(plot: Dictionary) -> bool:
	const SPACE := 3.0
	var square := Vector2i((plot["middle"] / CELL).floor())
	for x in range(-2, 3):
		for z in range(-2, 3):
			for other: Dictionary in _plots_in.get(square + Vector2i(x, z), []):
				if _overlap(plot, other, SPACE) and _overlap(other, plot, SPACE):
					return true
	return false


## If nothing separates two boxes along the sides of the first one.
func _overlap(one: Dictionary, other: Dictionary, space: float) -> bool:
	var half: Vector2 = one["size"] / 2.0 + Vector2(space, space)
	var middle := _turned(other["middle"] - one["middle"], -one["turn"])
	var reach := Vector2.ZERO
	for corner: Vector2 in [Vector2(0.5, 0.5), Vector2(0.5, -0.5)]:
		reach = reach.max(_turned(corner * other["size"], other["turn"] - one["turn"]).abs())
	return absf(middle.x) < half.x + reach.x and absf(middle.y) < half.y + reach.y


# ---------------------------------------------------------------- things beside the streets

func _line_with_things(street: Dictionary, at: Vector2) -> void:
	var points: PackedVector3Array = street["points"]
	var a := points[0]
	var b := points[1]
	var long := a.distance_to(b)
	var way := (b - a) / long
	var right := Vector3(-way.z, 0.0, way.x).normalized()
	var turn := atan2(way.x, way.z)
	var central := clampf(1.0 - Vector2(a.x, a.z).distance_to(at) / 700.0, 0.0, 1.0)
	if _random.randf() < 0.15 + 0.75 * central:
		for metres in range(24, int(long) - 16, 38):
			if _random.randf() < 0.8:
				_thing("lamp_post", a + way * metres + right * (STREET_HALF_WIDTH + 0.9), turn)
	for i in _random.randi_range(0, 1 + roundi(2.0 * central)):
		var pick := _random.randf()
		var what := "car" if pick < 0.66 else ("van" if pick < 0.88 else "bus")
		var place := a + way * _random.randf_range(14.0, maxf(long - 14.0, 15.0)) + right * _random.randf_range(-2.8, 2.8)
		_thing(what, place, turn + PI * _random.randi_range(0, 1) + _random.randf_range(-0.35, 0.35))


func _thing(what: String, at: Vector3, turn: float) -> void:
	things.append({ "what": what, "at": at, "turn": turn })


# ---------------------------------------------------------------- helpers

func _remember_road(points: PackedVector3Array, width: float) -> void:
	for i in points.size() - 1:
		var steps := maxi(ceili(points[i].distance_to(points[i + 1]) / 5.0), 1)
		for step in steps:
			var point := points[i].lerp(points[i + 1], float(step) / steps)
			var square := Vector2i(floori(point.x / CELL), floori(point.z / CELL))
			var known: PackedVector3Array = _road_points.get(square, PackedVector3Array())
			known.append(Vector3(point.x, point.z, width))
			_road_points[square] = known


func _remember_main_road(road: Dictionary) -> void:
	var points: PackedVector3Array = road["points"]
	for i in range(1, points.size()):
		var here := Vector2(points[i].x, points[i].z)
		var square := Vector2i((here / CELL).floor())
		if not _main_in.has(square):
			_main_in[square] = []
		_main_in[square].append({ "at": here, "height": points[i].y, "bridge": road["bridge"][i] == 1,
				"way": (here - Vector2(points[i - 1].x, points[i - 1].z)).normalized() })


## The closest point of a paved main road: at, height, way and bridge. Empty if none is near.
func _main_road_near(place: Vector2, reach: float) -> Dictionary:
	var best := {}
	var gap := reach
	var square := Vector2i((place / CELL).floor())
	var squares := ceili(reach / CELL)
	for x in range(-squares, squares + 1):
		for z in range(-squares, squares + 1):
			for point: Dictionary in _main_in.get(square + Vector2i(x, z), []):
				if point["at"].distance_to(place) < gap:
					gap = point["at"].distance_to(place)
					best = point
	return best


func _main_way(at: Vector2) -> Vector2:
	var near := _main_road_near(at, 600.0)
	return near["way"] if not near.is_empty() else Vector2.RIGHT


func _pick(mix: Dictionary) -> String:
	var sum := 0
	for what: String in mix:
		sum += mix[what]
	var roll := _random.randi_range(1, sum)
	for what: String in mix:
		roll -= mix[what]
		if roll <= 0:
			return what
	return mix.keys()[0]


func _shuffle(list: Array[Dictionary]) -> void:
	for i in range(list.size() - 1, 0, -1):
		var other := _random.randi_range(0, i)
		var kept := list[i]
		list[i] = list[other]
		list[other] = kept
