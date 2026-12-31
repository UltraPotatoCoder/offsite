extends AStarGrid2D
## Finds the way for one road over the coarse map, avoiding steep ground and water.

const CELL := 32.0
const HALF_CELLS := 256
## A slope this steep doubles the cost of a metre of road.
const EASY_GRADE := 0.06
const WATER_COST := 7.0
## Stops on high ground move to the lowest cell this near, so roads follow valleys.
const STOP_REACH := 8
const KEEP_BELOW := 75.0

var _heights := PackedFloat32Array()
var _water: Dictionary[Vector2i, bool]


func setup(ground: PackedFloat32Array, side: int, spacing: float, water: Dictionary[Vector2i, bool]) -> void:
	_water = water
	region = Rect2i(-HALF_CELLS, -HALF_CELLS, 2 * HALF_CELLS, 2 * HALF_CELLS)
	diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ALWAYS
	default_estimate_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	update()
	var step := int(CELL / spacing)
	_heights.resize(4 * HALF_CELLS * HALF_CELLS)
	for z in 2 * HALF_CELLS:
		for x in 2 * HALF_CELLS:
			var h := ground[z * step * side + x * step]
			_heights[z * 2 * HALF_CELLS + x] = h
			var cell := Vector2i(x - HALF_CELLS, z - HALF_CELLS)
			if h < 0.8 or water.has(cell):
				set_point_weight_scale(cell, WATER_COST)


func route(plan: Array) -> PackedVector2Array:
	var stops := plan.map(_easier_stop)
	var line := PackedVector2Array([stops[0]])
	for i in stops.size() - 1:
		var from := Vector2i((stops[i] / CELL).round())
		var to := Vector2i((stops[i + 1] / CELL).round())
		var cells := get_id_path(from, to)
		for j in range(1, cells.size() - 1):
			line.append(Vector2(cells[j]) * CELL)
		line.append(stops[i + 1])
	line = _without_dead_ends(line)
	# Rounds off the corners of the grid. Both ends stay where they are.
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
func _without_dead_ends(line: PackedVector2Array) -> PackedVector2Array:
	const LEAST_STEPS := 7
	var kept := PackedVector2Array()
	var i := 0
	while i < line.size():
		kept.append(line[i])
		var next := i + 1
		for j in range(line.size() - 1, i + LEAST_STEPS, -1):
			if line[j].distance_to(line[i]) < 1.1 * CELL:
				next = j
				break
		i = next
	return kept


## The same stop always gives the same answer, so roads that share one still meet.
func _easier_stop(stop: Vector2) -> Vector2:
	var cell := Vector2i((stop / CELL).round())
	if _height(cell) < KEEP_BELOW:
		return stop
	var best := cell
	for x in range(-STOP_REACH, STOP_REACH + 1):
		for z in range(-STOP_REACH, STOP_REACH + 1):
			var other := cell + Vector2i(x, z)
			if not _water.has(other) and _height(other) < _height(best):
				best = other
	return Vector2(best) * CELL


func _compute_cost(from: Vector2i, to: Vector2i) -> float:
	var distance := Vector2(from).distance_to(Vector2(to))
	var grade := absf(_height(to) - _height(from)) / (distance * CELL * EASY_GRADE)
	return distance * (1.0 + grade * grade)


func _height(cell: Vector2i) -> float:
	return _heights[(cell.y + HALF_CELLS) * 2 * HALF_CELLS + cell.x + HALF_CELLS]
