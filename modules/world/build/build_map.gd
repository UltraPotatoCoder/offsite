extends SceneTree
## Builds the whole map from layout.gd and terrain.comp. Needs a graphics card.
##
##   godot --path . --script res://modules/world/build/build_map.gd
##
## Add "-- --draft" for a quick look that saves nothing, and "--preview=<file.png>" for a
## picture of the map from above.

const Layout := preload("res://modules/world/build/layout.gd")
const Router := preload("res://modules/world/build/road_router.gd")

const OUTPUT := "res://modules/world/data/"
const HALF_MAP := 8192.0
const REGIONS := 8
const REGION_METRES := 2048.0
const SPACING := 2.0
const REGION_SIZE := 1024
const DRAFT_SPACING := 8.0
const DRAFT_SIZE := 256
const COARSE := DRAFT_SIZE * REGIONS

const PAVED_HALF_WIDTH := 4.5
const TRACK_HALF_WIDTH := 2.2
const BRIDGE_CLEARANCE := 5.0
## The steepest climb: metres up for each metre along.
const PAVED_CLIMB := 0.13
const TRACK_CLIMB := 0.20
const FORD_DEPTH := 0.35
const SAMPLE := 12.0 # metres between points on rivers and roads

## Steps of erosion with points every 64, 32, 16 and 8 m. The coarse ones lay out the
## big valleys, the fine ones add the small. Then how far the ground rises in each step,
## how fast water cuts, and the steepest slope that holds.
const EROSION_STEPS: Array[int] = [1600, 400, 300, 200]
const EROSION_SPEED: Array[float] = [1.0, 0.5, 0.25, 0.12]
## Steps in which water only finds its way, before it starts to cut.
const SETTLE_STEPS: Array[int] = [150, 200, 300, 400]
const RISE := 0.6
const CUTTING := 0.031
const STEEPEST := 0.95

enum Pass { SHAPE, PAINT, SCATTER, RISING }

## Average colour of each ground texture, for the preview.
const PREVIEW_COLOURS: Array[Color] = [
	Color("5f8a34"), Color("55592f"), Color("8a6b45"), Color("7d7f7c"), Color("d9b678"), Color("b3653f"),
	Color("5a4a35"), Color("eef3f7"), Color("4c4d50"), Color("8f8a80"), Color("a89a52"), Color("8b8c82"),
]

var _device: RenderingDevice
var _shader: RID
var _pipeline: RID
var _started := Time.get_ticks_msec()

## Ground height every 8 m. Rivers and erosion are added to it along the way.
var _ground := PackedFloat32Array()
## What erosion changed, every 8 m. Empty until then.
var _eroded := PackedFloat32Array()
var _rivers: Array[Dictionary] = []
var _roads: Array[Dictionary] = []
var _spots: Array[Dictionary] = []
## Road points by square of 32 m: x, z, height, 1 on a bridge.
var _road_squares: Dictionary[Vector2i, PackedVector4Array] = {}


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	var draft := false
	var preview := ""
	for argument in OS.get_cmdline_user_args():
		if argument == "--draft":
			draft = true
		elif argument.begins_with("--preview="):
			preview = argument.get_slice("=", 1)

	if not _open_device():
		quit(1)
		return
	_add_spots()
	_ground = _coarse_map(Pass.SHAPE)
	_say("land shaped")
	_trace_rivers()
	_ground = _coarse_map(Pass.SHAPE)
	_say("%d rivers" % _rivers.size())
	_erode()
	_ground = _coarse_map(Pass.SHAPE)
	_say("eroded")
	_trace_roads()
	_level_yards()
	_say("%d roads" % _roads.size())
	await _build_regions(draft, preview)
	if not draft:
		var paths := MapPaths.new()
		paths.rivers = _rivers
		paths.roads = _roads
		ResourceSaver.save(paths, OUTPUT + "paths.res", ResourceSaver.FLAG_COMPRESS)
	_say("done")
	_device.free_rid(_pipeline)
	_device.free_rid(_shader)
	_device.free()
	quit()


func _say(text: String) -> void:
	print("%6.1f s  %s" % [(Time.get_ticks_msec() - _started) / 1000.0, text])


# ---------------------------------------------------------------- graphics card

func _open_device() -> bool:
	_device = RenderingServer.create_local_rendering_device()
	if _device == null:
		printerr("Building the map needs a graphics card and the Forward+ renderer.")
		return false
	_shader = _load_shader("terrain.comp")
	_pipeline = _device.compute_pipeline_create(_shader)
	return _pipeline.is_valid()


func _load_shader(file: String) -> RID:
	var source := RDShaderSource.new()
	source.source_compute = FileAccess.get_file_as_string("res://modules/world/build/" + file)
	var spirv := _device.shader_compile_spirv_from_source(source)
	if not spirv.compile_error_compute.is_empty():
		printerr(file, ": ", spirv.compile_error_compute)
	return _device.shader_create_from_spirv(spirv)


func _uniforms(shader: RID, buffers: Array[RID]) -> RID:
	var uniforms: Array[RDUniform] = []
	for i in buffers.size():
		var uniform := RDUniform.new()
		uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
		uniform.binding = i
		uniform.add_id(buffers[i])
		uniforms.append(uniform)
	return _device.uniform_set_create(uniforms, shader, 0)


## Runs the passes for one region and returns { heights, control, tint, scatter }.
func _run_region(region: Vector2i, spacing: float, size: int, passes: Array[Pass]) -> Dictionary:
	var corner := Vector2(region) * REGION_METRES - Vector2(HALF_MAP, HALF_MAP)
	var area := Rect2(corner, Vector2(REGION_METRES, REGION_METRES))
	var rivers := _segments(_rivers, area.grow(950.0))
	var roads := _segments(_roads, area.grow(110.0), _spots)
	var sites := PackedVector4Array(Layout.SITES).to_byte_array()
	var bordered := (size + 2) * (size + 2)
	var cells := int(REGION_METRES / 8.0)
	var buffers: Array[RID] = [
		_device.storage_buffer_create(sites.size(), sites),
		_device.storage_buffer_create(rivers.size(), rivers),
		_device.storage_buffer_create(roads.size(), roads),
		_device.storage_buffer_create(bordered * 4),
		_device.storage_buffer_create(bordered * 48),
		_device.storage_buffer_create(size * size * 4),
		_device.storage_buffer_create(size * size * 4),
		_device.storage_buffer_create(cells * cells * 2 * 16),
	]
	var eroded := _eroded.to_byte_array()
	if eroded.is_empty():
		eroded.resize(16)
	buffers.append(_device.storage_buffer_create(eroded.size(), eroded))
	var uniform_set := _uniforms(_shader, buffers)

	for step in passes:
		var push := PackedByteArray()
		push.resize(64)
		push.encode_float(0, corner.x)
		push.encode_float(4, corner.y)
		push.encode_float(8, spacing)
		push.encode_s32(12, size)
		push.encode_s32(16, step)
		push.encode_s32(20, Layout.SITES.size())
		push.encode_s32(24, rivers.size() / 48 if not _segments_are_empty(rivers) else 0)
		push.encode_s32(28, roads.size() / 48 if not _segments_are_empty(roads) else 0)
		push.encode_float(32, Layout.CITY.x)
		push.encode_float(36, Layout.CITY.y)
		push.encode_float(40, Layout.HOME.x)
		push.encode_float(44, Layout.HOME.y)
		push.encode_s32(48, int(not _eroded.is_empty()))
		var groups := ceili((cells if step == Pass.SCATTER else size + 2) / 8.0)
		var list := _device.compute_list_begin()
		_device.compute_list_bind_compute_pipeline(list, _pipeline)
		_device.compute_list_bind_uniform_set(list, uniform_set, 0)
		_device.compute_list_set_push_constant(list, push, push.size())
		_device.compute_list_dispatch(list, groups, groups, 1)
		_device.compute_list_end()
		_device.submit()
		_device.sync()

	var result := { "heights": _device.buffer_get_data(buffers[3]).to_float32_array() }
	if Pass.PAINT in passes or Pass.RISING in passes:
		result["control"] = _device.buffer_get_data(buffers[5])
		result["tint"] = _device.buffer_get_data(buffers[6])
	if Pass.SCATTER in passes:
		result["scatter"] = _device.buffer_get_data(buffers[7]).to_float32_array()
	_device.free_rid(uniform_set)
	for buffer in buffers:
		_device.free_rid(buffer)
	return result


## Packs the parts of rivers or roads that touch an area, in the layout of Segment.
func _segments(paths: Array[Dictionary], area: Rect2, spots: Array[Dictionary] = []) -> PackedByteArray:
	var data := PackedFloat32Array()
	for spot in spots:
		var from: Vector2 = spot["at"]
		var to: Vector2 = spot.get("to", from)
		if area.grow(100.0).intersects(Rect2(from, Vector2.ZERO).expand(to).grow(spot["reach"])):
			data.append_array([from.x, from.y, spot["height"], spot["reach"], to.x, to.y, spot["height"], spot["reach"],
					1.0, 0.0, spot["code"], 0.0])
	for path in paths:
		var points: PackedVector3Array = path["points"]
		for i in points.size() - 1:
			var a := points[i]
			var b := points[i + 1]
			var box := Rect2(a.x, a.z, 0.0, 0.0).expand(Vector2(b.x, b.z))
			if not area.intersects(box, true):
				continue
			if path.has("widths"):
				data.append_array([a.x, a.z, a.y, path["widths"][i], b.x, b.z, b.y, path["widths"][i + 1],
						float(path["dry"]), 0.0, 0.0, 0.0])
			else:
				var in_air: bool = path["bridge"][i] == 1 and path["bridge"][i + 1] == 1
				data.append_array([a.x, a.z, a.y, path["width"], b.x, b.z, b.y, path["width"],
						float(path["paved"]), float(in_air), 0.0, 0.0])
	if data.is_empty():
		data.resize(12) # an empty buffer is not allowed
		data[0] = NAN
	return data.to_byte_array()


func _segments_are_empty(segments: PackedByteArray) -> bool:
	return is_nan(segments.decode_float(0))


# ---------------------------------------------------------------- coarse map

## One value every 8 m over the whole map: ground heights, or where the ground rises.
func _coarse_map(what: Pass) -> PackedFloat32Array:
	var passes: Array[Pass] = [Pass.SHAPE]
	if what != Pass.SHAPE:
		passes.append(what)
	var rows: Array[PackedByteArray] = []
	rows.resize(COARSE)
	for z in REGIONS:
		for x in REGIONS:
			var maps := _run_region(Vector2i(x, z), DRAFT_SPACING, DRAFT_SIZE, passes)
			var bordered := what == Pass.SHAPE
			var data: PackedByteArray = maps["heights"].to_byte_array() if bordered else maps["control"]
			var stride := DRAFT_SIZE + 2 if bordered else DRAFT_SIZE
			for row in DRAFT_SIZE:
				var from := ((row + 1) * stride + 1 if bordered else row * stride) * 4
				rows[z * DRAFT_SIZE + row].append_array(data.slice(from, from + DRAFT_SIZE * 4))
	var all := PackedByteArray()
	for row in rows:
		all.append_array(row)
	return all.to_float32_array()


func _erode() -> void:
	var rising := _coarse_map(Pass.RISING)
	# Rivers end at the surface of the sea, so valleys must not be cut below it.
	var start := _ground.duplicate()
	for i in start.size():
		start[i] = maxf(start[i], 0.0)
	var shader := _load_shader("erosion.comp")
	var pipeline := _device.compute_pipeline_create(shader)
	var ground := Image.create_from_data(COARSE, COARSE, false, Image.FORMAT_RF, start.to_byte_array())
	var lift := Image.create_from_data(COARSE, COARSE, false, Image.FORMAT_RF, rising.to_byte_array())
	var heights: Image
	for level in EROSION_STEPS.size():
		var side := COARSE >> (EROSION_STEPS.size() - 1 - level)
		if heights == null:
			heights = _resized(ground, side)
		else:
			heights.resize(side, side, Image.INTERPOLATE_CUBIC)
		heights = _erode_level(shader, pipeline, heights, _resized(ground, side), _resized(lift, side),
				level)
	var after := heights.get_data().to_float32_array()
	var order := after.duplicate()
	order.sort()
	_say("highest point %d m" % order[-1])
	_eroded.resize(after.size())
	for i in after.size():
		_eroded[i] = after[i] - start[i]
	_device.free_rid(pipeline)
	_device.free_rid(shader)


func _resized(image: Image, side: int) -> Image:
	var copy: Image = image.duplicate()
	copy.resize(side, side, Image.INTERPOLATE_NEAREST)
	return copy


func _erode_level(shader: RID, pipeline: RID, heights: Image, ground: Image, lift: Image, level: int) -> Image:
	var side := heights.get_width()
	var bytes := side * side * 4
	var buffers: Array[RID] = [
		_device.storage_buffer_create(bytes, heights.get_data()),
		_device.storage_buffer_create(bytes),
		_device.storage_buffer_create(bytes),
		_device.storage_buffer_create(bytes),
		_device.storage_buffer_create(bytes),
		_device.storage_buffer_create(bytes, lift.get_data()),
		_device.storage_buffer_create(bytes, ground.get_data()),
	]
	_device.buffer_clear(buffers[2], 0, bytes)
	_device.buffer_clear(buffers[3], 0, bytes)
	var uniform_set := _uniforms(shader, buffers)
	var groups := ceili(side / 16.0)
	var step := -2 * side if level == 0 else 0
	var settled := SETTLE_STEPS[level]
	while step < settled + EROSION_STEPS[level]:
		# Short bursts, so the screen does not freeze and the driver does not give up.
		var speed := EROSION_SPEED[level] if step >= settled else 0.0
		for burst in 25:
			for mode: int in ([4, 5] if step < 0 else [0, 1, 3, 2]):
				var push := PackedByteArray()
				push.resize(32)
				push.encode_s32(0, side)
				push.encode_s32(4, mode)
				push.encode_float(8, 2.0 * HALF_MAP / side)
				push.encode_float(12, CUTTING * speed)
				push.encode_float(16, STEEPEST)
				push.encode_float(20, RISE * speed)
				push.encode_float(24, speed)
				var list := _device.compute_list_begin()
				_device.compute_list_bind_compute_pipeline(list, pipeline)
				_device.compute_list_bind_uniform_set(list, uniform_set, 0)
				_device.compute_list_set_push_constant(list, push, push.size())
				_device.compute_list_dispatch(list, groups, groups, 1)
				_device.compute_list_end()
			step += 2
		_device.submit()
		_device.sync()
	var result := Image.create_from_data(side, side, false, Image.FORMAT_RF, _device.buffer_get_data(buffers[0]))
	_device.free_rid(uniform_set)
	for buffer in buffers:
		_device.free_rid(buffer)
	return result


func _ground_at(place: Vector2) -> float:
	var grid := ((place + Vector2(HALF_MAP, HALF_MAP)) / DRAFT_SPACING).clampf(0.0, COARSE - 1.001)
	var cell := Vector2i(grid)
	var part := grid - Vector2(cell)
	var index := cell.y * COARSE + cell.x
	return lerpf(lerpf(_ground[index], _ground[index + 1], part.x),
			lerpf(_ground[index + COARSE], _ground[index + COARSE + 1], part.x), part.y)


# ---------------------------------------------------------------- rivers

func _trace_rivers() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 1.0 / 420.0
	noise.fractal_octaves = 3
	for plan in Layout.RIVERS:
		var line := _smooth_line(PackedVector2Array(plan["points"]))
		# Bends, which fade out at both ends so rivers still meet.
		for i in line.size():
			var ends := minf(1.0, minf(i, line.size() - 1 - i) / 25.0)
			var place := line[i]
			line[i] += ends * 75.0 * Vector2(
					noise.get_noise_2d(place.x, place.y), noise.get_noise_2d(place.x + 5000.0, place.y))

		var levels := PackedFloat32Array()
		for place in line:
			levels.append(_ground_at(place) - 1.5)
		var last := INF
		if plan.has("leaves"):
			last = _nearest_point(_rivers[plan["leaves"]], line[0]).y
		var lowest := 0.0
		if plan.has("joins"):
			lowest = _nearest_point(_rivers[plan["joins"]], line[-1]).y
		for i in levels.size():
			last = maxf(minf(last, levels[i]), lowest)
			levels[i] = last
		levels = _blurred(levels, 14)
		if plan.has("joins"):
			for i in 12:
				var index := levels.size() - 12 + i
				levels[index] = lerpf(levels[index], lowest, (i + 1) / 12.0)

		var points := PackedVector3Array()
		var widths := PackedFloat32Array()
		var range_: Array = plan["width"]
		for i in line.size():
			points.append(Vector3(line[i].x, levels[i], line[i].y))
			widths.append(lerpf(range_[0], range_[1], float(i) / (line.size() - 1)))
		_rivers.append({ "name": plan["name"], "dry": plan.get("dry", false), "points": points, "widths": widths })


func _nearest_point(path: Dictionary, place: Vector2) -> Vector3:
	var best := Vector3(INF, 0.0, INF)
	for point: Vector3 in path["points"]:
		if Vector2(point.x, point.z).distance_squared_to(place) < Vector2(best.x, best.z).distance_squared_to(place):
			best = point
	return best


# ---------------------------------------------------------------- roads

func _trace_roads() -> void:
	# Finding the way is slow, so every road gets its own thread.
	var routes: Array[PackedVector2Array] = []
	routes.resize(Layout.ROADS.size())
	var water := _water_cells()
	var find := func(index: int) -> void:
		var router: Router = Router.new()
		router.setup(_ground, COARSE, DRAFT_SPACING, water)
		routes[index] = router.route(Layout.ROADS[index]["points"])
	var task := WorkerThreadPool.add_group_task(find, routes.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(task)

	for i in routes.size():
		var paved: bool = Layout.ROADS[i]["paved"]
		var line := _smooth_line(routes[i])
		for from_end in 2:
			_join_road(line, from_end == 1)
		var heights := PackedFloat32Array()
		var pinned := PackedByteArray()
		var bridge := PackedByteArray()
		for place in line:
			var ground := maxf(_ground_at(place), 1.2)
			var river := _river_at(place)
			var on_bridge := false
			var fixed := false
			if not river.is_empty() and not river["dry"]:
				if paved and river["gap"] < 7.0:
					on_bridge = true
					fixed = true
					ground = river["level"] + BRIDGE_CLEARANCE
				elif not paved and river["gap"] < 0.0:
					fixed = true
					ground = river["level"] - FORD_DEPTH
			var shared := _road_near(place)
			if shared.is_finite():
				# Two roads in one place need the same height.
				ground = shared.z
				on_bridge = shared.w > 0.5
				fixed = true
			heights.append(ground)
			pinned.append(int(fixed))
			bridge.append(int(on_bridge))
		# Meet the roads that are already there at their height.
		for end: int in [0, line.size() - 1]:
			for road in _roads:
				var other := _nearest_point(road, line[end])
				if Vector2(other.x, other.z).distance_to(line[end]) < 20.0:
					heights[end] = other.y
					pinned[end] = 1
		heights = _levelled(heights, pinned)
		heights = _gentle(line, heights, pinned, PAVED_CLIMB if paved else TRACK_CLIMB)
		var points := PackedVector3Array()
		for j in line.size():
			points.append(Vector3(line[j].x, heights[j], line[j].y))
		for j in line.size():
			var square := Vector2i((line[j] / 32.0).floor())
			var known: PackedVector4Array = _road_squares.get(square, PackedVector4Array())
			known.append(Vector4(line[j].x, line[j].y, heights[j], bridge[j]))
			_road_squares[square] = known
		_roads.append({
			"name": Layout.ROADS[i]["name"], "paved": paved, "points": points, "bridge": bridge,
			"width": PAVED_HALF_WIDTH if paved else TRACK_HALF_WIDTH,
		})


## The point of an earlier road within 16 m as x, z, height, bridge, or infinity.
func _road_near(place: Vector2) -> Vector4:
	var best := Vector4.INF
	var gap := 16.0
	var square := Vector2i((place / 32.0).floor())
	for x in range(-1, 2):
		for z in range(-1, 2):
			for point in _road_squares.get(square + Vector2i(x, z), PackedVector4Array()):
				var here := Vector2(point.x, point.y).distance_to(place)
				if here < gap:
					gap = here
					best = point
	return best


## Hills, yards and clearings, with the number terrain.comp knows them by.
func _add_spots() -> void:
	for spot in Layout.SPOTS:
		# Yards need the height of the road beside them, so they wait for the roads.
		var code: int = { Layout.Spot.RAISE: 1, Layout.Spot.CLEAR: 2, Layout.Spot.LOWER: 4, Layout.Spot.PAVE: 3 }[spot["kind"]]
		_spots.append({
			"at": spot["at"], "to": spot.get("to", spot["at"]), "reach": spot["reach"],
			"height": spot.get("height", 0.0), "code": float(code),
		})
	for ruin in Layout.OUTSKIRTS:
		_spots.append({ "at": ruin["at"], "to": ruin["at"], "reach": 24.0, "height": 0.0, "code": 2.0 })
	for lot in Layout.city_lots():
		var half := Vector2(lot["size"].x / 2.0 - 14.0, 0.0).rotated(-Layout.CITY_TURN)
		_spots.append({ "at": lot["at"] - half, "to": lot["at"] + half, "reach": 20.0, "height": 0.0, "code": 2.0 })


## Gives every yard the height of the road beside it, or else of the ground.
func _level_yards() -> void:
	for spot in _spots:
		if spot["code"] != 3.0:
			continue
		var middle: Vector2 = (spot["at"] + spot["to"]) / 2.0
		spot["height"] = _ground_at(middle)
		for road in _roads:
			var beside := _nearest_point(road, middle)
			if Vector2(beside.x, beside.z).distance_to(middle) < spot["reach"] + 25.0:
				spot["height"] = beside.y
		spot["code"] = 0.0


## Moves the end of a road onto the road it meets, and eases the last stretch over.
func _join_road(line: PackedVector2Array, from_end: bool) -> void:
	const EASE := 14
	var end := line.size() - 1 if from_end else 0
	var target := Vector2.INF
	for road in _roads:
		var other := _nearest_point(road, line[end])
		if Vector2(other.x, other.z).distance_to(line[end]) < minf(90.0, target.distance_to(line[end])):
			target = Vector2(other.x, other.z)
	if not target.is_finite():
		return
	var shift := target - line[end]
	for i in mini(EASE, line.size()):
		line[end - i if from_end else i] += shift * smoothstep(EASE, 0.0, i)


## Relaxes a height profile into an even road that still follows the ground.
func _levelled(heights: PackedFloat32Array, pinned: PackedByteArray) -> PackedFloat32Array:
	const HOLD := 0.045
	var ground := heights.duplicate()
	for pass_ in 160:
		for i in range(1, heights.size() - 1):
			if pinned[i] == 0:
				heights[i] = (heights[i - 1] + heights[i + 1] + HOLD * ground[i]) / (2.0 + HOLD)
	return heights



## The nearest heights that never climb faster than allowed. It cuts through the tops and
## fills the dips by the same amount. Pinned points stay, unless two of them are too
## close together for the climb between them.
func _gentle(line: PackedVector2Array, heights: PackedFloat32Array, pinned: PackedByteArray, climb: float) -> PackedFloat32Array:
	var count := heights.size()
	# Highest and lowest allowed by all points, then by the pinned ones alone.
	var top := heights.duplicate()
	var low := heights.duplicate()
	var pin_top := heights.duplicate()
	var pin_low := heights.duplicate()
	for i in count:
		if pinned[i] == 0:
			pin_top[i] = INF
			pin_low[i] = -INF
	for step: int in [1, -1]:
		var i := 1 if step == 1 else count - 2
		while i >= 0 and i < count:
			var rise := climb * line[i].distance_to(line[i - step])
			top[i] = minf(top[i], top[i - step] + rise)
			low[i] = maxf(low[i], low[i - step] - rise)
			pin_top[i] = minf(pin_top[i], pin_top[i - step] + rise)
			pin_low[i] = maxf(pin_low[i], pin_low[i - step] - rise)
			i += step
	var result := heights.duplicate()
	for i in count:
		if pin_low[i] > pin_top[i]:
			result[i] = (pin_low[i] + pin_top[i]) / 2.0
		else:
			result[i] = clampf((top[i] + low[i]) / 2.0, pin_low[i], pin_top[i])
		if pinned[i] == 1:
			result[i] = heights[i]
	# Rounds off the kinks where a climb starts and ends.
	for pass_ in 6:
		var before := result.duplicate()
		for i in range(1, count - 1):
			if pinned[i] == 0:
				result[i] = (before[i - 1] + 2.0 * before[i] + before[i + 1]) / 4.0
	return result


## The closest river as { gap, level, dry }, with gap the distance to its bank, or empty
## when there is none within 60 m.
func _river_at(place: Vector2) -> Dictionary:
	var best := {}
	for river in _rivers:
		var points: PackedVector3Array = river["points"]
		for i in points.size():
			var gap: float = Vector2(points[i].x, points[i].z).distance_to(place) - river["widths"][i]
			if gap < best.get("gap", 60.0):
				best = { "gap": gap, "level": points[i].y, "dry": river["dry"] }
	return best


## Which routing cells hold water, so roads cross it instead of following it.
func _water_cells() -> Dictionary[Vector2i, bool]:
	var found: Dictionary[Vector2i, bool] = {}
	for river in _rivers:
		if river["dry"]:
			continue
		for i in river["points"].size():
			var point: Vector3 = river["points"][i]
			var reach: float = river["widths"][i] + 14.0
			for x in range(floori((point.x - reach) / Router.CELL), ceili((point.x + reach) / Router.CELL) + 1):
				for z in range(floori((point.z - reach) / Router.CELL), ceili((point.z + reach) / Router.CELL) + 1):
					if Vector2(x, z).distance_to(Vector2(point.x, point.z) / Router.CELL) * Router.CELL < reach:
						found[Vector2i(x, z)] = true
	return found


# ---------------------------------------------------------------- lines

## A soft curve through the points, with one point every SAMPLE metres.
func _smooth_line(points: PackedVector2Array) -> PackedVector2Array:
	var curve := Curve2D.new()
	curve.bake_interval = 4.0
	for i in points.size():
		var before := points[maxi(i - 1, 0)]
		var after := points[mini(i + 1, points.size() - 1)]
		var along := (after - before).normalized()
		var reach_in := points[i].distance_to(before) / 3.0
		var reach_out := points[i].distance_to(after) / 3.0
		curve.add_point(points[i], -along * reach_in, along * reach_out)
	var count := maxi(2, roundi(curve.get_baked_length() / SAMPLE))
	var line := PackedVector2Array()
	for i in count + 1:
		line.append(curve.sample_baked(curve.get_baked_length() * i / count, true))
	return line


func _blurred(values: PackedFloat32Array, reach: int) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for i in values.size():
		# The window shrinks towards the ends, so the first and last value stay.
		var here := mini(reach, mini(i, values.size() - 1 - i))
		var sum := 0.0
		for j in range(i - here, i + here + 1):
			sum += values[j]
		result.append(sum / (2 * here + 1))
	return result


# ---------------------------------------------------------------- output

func _build_regions(draft: bool, preview: String) -> void:
	var spacing := DRAFT_SPACING if draft else SPACING
	var size := DRAFT_SIZE if draft else REGION_SIZE
	var picture := Image.create_empty(COARSE, COARSE, false, Image.FORMAT_RGB8)
	var tiles: Array[PackedByteArray] = []
	tiles.resize(MapScatter.TILES * MapScatter.TILES)
	var jobs: Array[int] = []
	var folder := OUTPUT + "terrain"
	if not draft:
		DirAccess.make_dir_recursive_absolute(folder)

	for z in REGIONS:
		for x in REGIONS:
			var region := Vector2i(x, z)
			var maps := _run_region(region, spacing, size, [Pass.SHAPE, Pass.PAINT, Pass.SCATTER])
			var finish := func() -> void:
				if not preview.is_empty():
					_draw_preview(picture, region, maps, size)
				_sort_scatter(tiles, region, maps["scatter"])
				if not draft:
					_save_region(folder, region, maps)
			jobs.append(WorkerThreadPool.add_task(finish, true))
			# Only a few regions at a time, because each one is large.
			if jobs.size() >= 8:
				WorkerThreadPool.wait_for_task_completion(jobs.pop_front())
	for job in jobs:
		WorkerThreadPool.wait_for_task_completion(job)
	_say("regions built")

	var scatter := MapScatter.new()
	var total := 0
	for tile in tiles:
		scatter.starts.append(total)
		total += tile.size() / MapScatter.BYTES
		scatter.items.append_array(tile)
	scatter.starts.append(total)
	_say("%d trees, bushes and rocks" % total)
	if not draft:
		ResourceSaver.save(scatter, OUTPUT + "scatter.res", ResourceSaver.FLAG_COMPRESS)
	if not preview.is_empty():
		await process_frame # the parts are put together at the end of a frame
		_draw_roads(picture)
		picture.save_png(preview)


func _save_region(folder: String, region: Vector2i, maps: Dictionary) -> void:
	var bordered: PackedByteArray = maps["heights"].to_byte_array()
	var heights := PackedByteArray()
	for row in REGION_SIZE:
		var from := ((row + 1) * (REGION_SIZE + 2) + 1) * 4
		heights.append_array(bordered.slice(from, from + REGION_SIZE * 4))
	var data := Terrain3DRegion.new()
	data.region_size = REGION_SIZE
	data.vertex_spacing = SPACING
	data.location = region - Vector2i(REGIONS / 2, REGIONS / 2)
	data.height_map = Image.create_from_data(REGION_SIZE, REGION_SIZE, false, Image.FORMAT_RF, heights)
	data.control_map = Image.create_from_data(REGION_SIZE, REGION_SIZE, false, Image.FORMAT_RF, maps["control"])
	var tint := Image.create_from_data(REGION_SIZE, REGION_SIZE, false, Image.FORMAT_RGBA8, maps["tint"])
	tint.generate_mipmaps()
	data.color_map = tint
	data.calc_height_range()
	var path := folder.path_join(Terrain3DUtil.location_to_filename(data.location))
	var error := ResourceSaver.save(data, path, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		printerr("Could not save %s: %s" % [path, error_string(error)])


func _sort_scatter(tiles: Array[PackedByteArray], region: Vector2i, found: PackedFloat32Array) -> void:
	var per_region := MapScatter.TILES / REGIONS
	var own: Array[PackedByteArray] = []
	own.resize(per_region * per_region)
	for i in range(0, found.size(), 4):
		var kind := int(found[i + 3])
		if kind == 0:
			continue
		var place := Vector2(found[i], found[i + 1]) + Vector2(HALF_MAP, HALF_MAP) - Vector2(region) * REGION_METRES
		var tile := Vector2i(place / MapScatter.TILE).clampi(0, per_region - 1)
		var within := (place - Vector2(tile) * MapScatter.TILE) / MapScatter.TILE * 65535.0
		var item := PackedByteArray()
		item.resize(MapScatter.BYTES)
		item.encode_u16(0, clampi(int(within.x), 0, 65535))
		item.encode_u16(2, clampi(int(within.y), 0, 65535))
		item.encode_u16(4, clampi(roundi((found[i + 2] - MapScatter.LOWEST) / MapScatter.HEIGHT_STEP), 0, 65535))
		item.encode_u8(6, kind)
		item.encode_u8(7, clampi(int(fmod(found[i + 3], 1.0) * 256.0), 0, 255))
		own[tile.y * per_region + tile.x].append_array(item)
	for z in per_region:
		for x in per_region:
			tiles[(region.y * per_region + z) * MapScatter.TILES + region.x * per_region + x] = own[z * per_region + x]


## The map from above, lit from the north west, one point per 8 m.
func _draw_preview(picture: Image, region: Vector2i, maps: Dictionary, size: int) -> void:
	var step := size / DRAFT_SIZE
	var stride := size + 2
	var heights: PackedFloat32Array = maps["heights"]
	var control: PackedByteArray = maps["control"]
	var tint: PackedByteArray = maps["tint"]
	var metres := REGION_METRES / size
	var sun := Vector3(-0.5, 0.75, -0.43).normalized()
	var own := Image.create_empty(DRAFT_SIZE, DRAFT_SIZE, false, Image.FORMAT_RGB8)
	for z in DRAFT_SIZE:
		for x in DRAFT_SIZE:
			var at := (z * step + 1) * stride + x * step + 1
			var h := heights[at]
			var normal := Vector3(heights[at - 1] - heights[at + 1], 2.0 * metres,
					heights[at - stride] - heights[at + stride]).normalized()
			var i := (z * step * size + x * step) * 4
			var bits := control.decode_u32(i)
			var colour := PREVIEW_COLOURS[bits >> 27 & 31].lerp(
					PREVIEW_COLOURS[bits >> 22 & 31], (bits >> 14 & 255) / 255.0)
			colour *= Color(tint[i] / 255.0, tint[i + 1] / 255.0, tint[i + 2] / 255.0)
			colour *= 0.35 + 0.85 * maxf(0.0, normal.dot(sun))
			if h < 0.0:
				colour = Color("2f6f86").lerp(Color("16394f"), clampf(-h / 30.0, 0.0, 1.0))
			own.set_pixel(x, z, colour)
	picture.blit_rect.call_deferred(own, Rect2i(0, 0, DRAFT_SIZE, DRAFT_SIZE), region * DRAFT_SIZE)


func _draw_roads(picture: Image) -> void:
	for road in _roads:
		var points: PackedVector3Array = road["points"]
		for i in points.size() - 1:
			for part in 3:
				var place := points[i].lerp(points[i + 1], part / 3.0)
				var pixel := Vector2i((Vector2(place.x, place.z) + Vector2(HALF_MAP, HALF_MAP)) / DRAFT_SPACING)
				var colour := Color("f4d35e") if road["paved"] else Color("e8e0d0")
				if road["bridge"][i] == 1:
					colour = Color("e4572e")
				picture.fill_rect(Rect2i(pixel, Vector2i(2, 2) if road["paved"] else Vector2i.ONE), colour)
