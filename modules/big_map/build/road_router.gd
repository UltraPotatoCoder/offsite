extends AStarGrid2D
## Finds the way for one road over the coarse map, avoiding steep ground and water.

const CELL := 32.0
const HALF_CELLS := 512
## A slope this steep doubles the cost of a metre of road.
const EASY_GRADE := 0.06
const WATER_COST := 7.0
## The sea costs far more, so only the shortest crossings are worth a bridge.
const SEA_COST := 16.0
## How far from a straight line between its stops a road looks for a way.
const DETOUR := 70
## A road that is there already is this much cheaper than new ground.
const USED_COST := 0.4
## Stops on high ground move to the lowest cell this near, so roads follow valleys.
const STOP_REACH := 8
const KEEP_BELOW := 75.0

var _heights := PackedFloat32Array()
var _water: Dictionary[Vector2i, bool]
var _used: Dictionary[Vector2i, bool]
var _cells: Array[Vector2i] = []


## Only reads the part of the map around the stops, because reading all of it is slow.
func setup(ground: PackedFloat32Array, side: int, spacing: float, water: Dictionary[Vector2i, bool],
		used: Dictionary[Vector2i, bool], stops: Array) -> void:
	_water = water
	_used = used
	var area := Rect2i(Vector2i((stops[0] / CELL).round()), Vector2i.ONE)
	for stop: Vector2 in stops:
		area = area.expand(Vector2i((stop / CELL).round()))
	region = area.grow(DETOUR).intersection(Rect2i(-HALF_CELLS, -HALF_CELLS, 2 * HALF_CELLS, 2 * HALF_CELLS))
	diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ALWAYS
	default_estimate_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	update()
	var step := int(CELL / spacing)
	_heights.resize(4 * HALF_CELLS * HALF_CELLS)
	for z in range(region.position.y + HALF_CELLS, region.end.y + HALF_CELLS):
		for x in range(region.position.x + HALF_CELLS, region.end.x + HALF_CELLS):
			var h := ground[z * step * side + x * step]
			_heights[z * 2 * HALF_CELLS + x] = h
			var cell := Vector2i(x - HALF_CELLS, z - HALF_CELLS)
			if used.has(cell):
				set_point_weight_scale(cell, USED_COST)
			elif water.has(cell):
				set_point_weight_scale(cell, WATER_COST)
			elif h < 0.5:
				set_point_weight_scale(cell, SEA_COST)


## The way past all stops, in the pieces that do not follow a road that is there already.
func route(plan: Array) -> Array[PackedVector2Array]:
	var stops := plan.map(_easier_stop)
	for end: int in [0, stops.size() - 1]:
		stops[end] = _on_road(stops[end])
	_cells = []
	for i in stops.size() - 1:
		_cells.append_array(get_id_path(Vector2i((stops[i] / CELL).round()), Vector2i((stops[i + 1] / CELL).round())))
	_cells = _without_dead_ends(_cells)
	var pieces: Array[PackedVector2Array] = []
	var piece := PackedVector2Array()
	for i in _cells.size():
		var here := _used.has(_cells[i])
		if here and piece.is_empty() and i + 1 < _cells.size() and _used.has(_cells[i + 1]):
			continue
		piece.append(Vector2(_cells[i]) * CELL)
		if here and piece.size() > 1:
			pieces.append(_rounded(piece))
			piece = PackedVector2Array()
			if i + 1 < _cells.size() and not _used.has(_cells[i + 1]):
				piece.append(Vector2(_cells[i]) * CELL)
	if piece.size() > 1:
		pieces.append(_rounded(piece))
	return pieces.filter(func(line: PackedVector2Array) -> bool: return line.size() > 2)


## The way from a place to the first cell with a road on the way to a goal. Nothing if that
## way is through water. It sets off in the given direction, without a sharp turn.
func link(start: Vector2, goal: Vector2, way: Vector2) -> PackedVector2Array:
	const TURN := 3
	var first := Vector2i((start / CELL).round())
	for x in range(-TURN, TURN + 1):
		for z in range(-TURN, TURN + 1):
			var cell := first + Vector2i(x, z)
			if region.has_point(cell) and not _used.has(cell) and cell != first and Vector2(x, z).normalized().dot(way) < 0.35:
				set_point_solid(cell)
	_cells = []
	for cell in get_id_path(Vector2i((start / CELL).round()), Vector2i((goal / CELL).round())):
		_cells.append(cell)
		if _used.has(cell):
			break
		if _cells.size() > 1 and (_water.has(cell) or _height(cell) < 0.5):
			return PackedVector2Array()
	var line := PackedVector2Array()
	for cell in _cells:
		line.append(Vector2(cell) * CELL)
	if line.size() < 2:
		return PackedVector2Array([start, goal])
	line[0] = start
	return _rounded(line)


## Remembers where this road went, for the next ones.
func mark(used: Dictionary[Vector2i, bool]) -> void:
	for cell in _cells:
		used[cell] = true


## Rounds off the corners of the grid. Both ends stay where they are.
func _rounded(line: PackedVector2Array) -> PackedVector2Array:
	for pass_ in 6:
		var before := line.duplicate()
		for i in range(1, line.size() - 1):
			line[i] = (before[i - 1] + 2.0 * before[i] + before[i + 1]) / 4.0
	var thinned := PackedVector2Array()
	for i in line.size():
		if i % 2 == 0 or i == line.size() - 1:
			thinned.append(line[i])
	return thinned


## Cuts out stretches where a road goes somewhere and comes back the same way.
func _without_dead_ends(line: Array[Vector2i]) -> Array[Vector2i]:
	var kept: Array[Vector2i] = []
	var i := 0
	while i < line.size():
		kept.append(line[i])
		var next := i + 1
		for j in range(line.size() - 1, i + 1, -1):
			if Vector2(line[j] - line[i]).length() < 1.1:
				next = j
				break
		i = next
	return kept


## The same stop always gives the same answer, so roads that share one still meet.
func _easier_stop(stop: Vector2) -> Vector2:
	var cell := Vector2i((stop / CELL).round())
	if _height(cell) < 0.5 and not _water.has(cell):
		return _ashore(cell, stop)
	if _height(cell) < KEEP_BELOW:
		return stop
	var best := cell
	for x in range(-STOP_REACH, STOP_REACH + 1):
		for z in range(-STOP_REACH, STOP_REACH + 1):
			var other := cell + Vector2i(x, z)
			if not _water.has(other) and _height(other) > 1.5 and _height(other) < _height(best):
				best = other
	return Vector2(best) * CELL


## The nearest cell with an earlier road, or the same place if there is none near. Roads are
## cut short where they would turn round at a stop, so they do not all reach theirs.
func _on_road(stop: Vector2) -> Vector2:
	const REACH := 8
	var cell := Vector2i((stop / CELL).round())
	if _used.has(cell):
		return stop
	var best := stop
	var gap := INF
	for x in range(-REACH, REACH + 1):
		for z in range(-REACH, REACH + 1):
			var far := Vector2(x, z).length()
			if far < gap and _used.has(cell + Vector2i(x, z)):
				gap = far
				best = Vector2(cell + Vector2i(x, z)) * CELL
	return best


## The nearest land to a stop that is in the sea, for when the coast was painted anew.
func _ashore(cell: Vector2i, stop: Vector2) -> Vector2:
	const REACH := 20
	var best := stop
	var gap := INF
	for x in range(-REACH, REACH + 1):
		for z in range(-REACH, REACH + 1):
			var other := cell + Vector2i(x, z)
			var far := Vector2(x, z).length()
			if far < gap and region.has_point(other) and _height(other) > 1.5:
				gap = far
				best = Vector2(other) * CELL
	return best


func _compute_cost(from: Vector2i, to: Vector2i) -> float:
	var distance := Vector2(from).distance_to(Vector2(to))
	var grade := absf(_height(to) - _height(from)) / (distance * CELL * EASY_GRADE)
	return distance * (1.0 + grade * grade)


## Never more than the real cost, or the cheap roads would be missed.
func _estimate_cost(from: Vector2i, to: Vector2i) -> float:
	return USED_COST * Vector2(from).distance_to(Vector2(to))


func _height(cell: Vector2i) -> float:
	return _heights[(cell.y + HALF_CELLS) * 2 * HALF_CELLS + cell.x + HALF_CELLS]
