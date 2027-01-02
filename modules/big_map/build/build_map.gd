extends SceneTree
## Builds the 32 x 32 km map from painting.json, layout.gd and terrain.comp. Needs a
## graphics card.
##
##   godot --path . --script res://modules/big_map/build/build_map.gd
##
## Add "-- --draft" for a quick look that saves nothing, and "--preview=<file.png>" for a
## picture of the map from above. "--dump=<folder>" writes the heights and the paths as
## plain files for other tools. "--only=8,14" or "--only=7,13,10,15" builds one
## square, or all from the first to the second, in full detail after a quick draft of the
## rest, and saves them. "--painting=<file.json>" uses another painting.

const Layout := preload("res://modules/big_map/build/layout.gd")
const Tracks := preload("res://modules/big_map/build/tracks.gd")
const Router := preload("res://modules/big_map/build/road_router.gd")
const Planner := preload("res://modules/big_map/build/town_planner.gd")

const HERE := "res://modules/big_map/build/"
const OUTPUT := "res://modules/big_map/data/"
const HALF_MAP := 16384.0
const REGIONS := 16
const REGION_METRES := 2048.0
const SPACING := 2.0
const REGION_SIZE := 1024
## The colour of the sea bed where there is no land near.
const DEEP := -48.0

const PAVED_HALF_WIDTH := 4.5
const TRACK_HALF_WIDTH := 2.2
const BRIDGE_CLEARANCE := 5.0
## The steepest climb: metres up for each metre along.
const PAVED_CLIMB := 0.13
const TRACK_CLIMB := 0.20
const FORD_DEPTH := 0.35
const STEEPEST_RIVER := 0.06
## Paved roads cross the sea on a bridge where it is deeper than this.
const SEA_BRIDGE := -1.5
const SEA_CLEARANCE := 9.0
const SAMPLE := 12.0 # metres between points on rivers and roads
const TRACK_SAMPLE := 2.0 # and on dirt bike tracks, which have jumps
## The point of a track with the start line, behind the last banked corner.
const START_LINE := 8

## Steps of erosion with points every 64, 32, 16 and 8 m. A draft does only the first two. The coarse ones lay out the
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
## Metres between points of the coarse map, its points along one region and along the map.
var _coarse_spacing := 8.0
var _coarse_size := 256
var _coarse := 4096
## The softened painting, and what erosion changed, on the graphics card.
var _painting: RID
var _painting_side := 0
var _painted_biomes := PackedByteArray()
## How dangerous each painted square is, 1 to 4, and 0 in the sea.
var _painted_danger := PackedByteArray()
var _painting_cell := 32.0
var _eroded_buffer: RID
var _eroded_side := 0 # 0 before the erosion
## Regions with land in or near them. The others are open sea and get no file.
var _has_land: Dictionary[Vector2i, bool] = {}
var _started := Time.get_ticks_msec()

## Ground height at every coarse point. Rivers and erosion are added to it along the way.
var _ground := PackedFloat32Array()
var _rivers: Array[Dictionary] = []
var _roads: Array[Dictionary] = []
var _spots: Array[Dictionary] = []
var _tracks: Array[Dictionary] = []
var _towns := Planner.new()
## Bridges that were drawn in the painter: x, z, x2, z2 in metres, and text.
var _drawn_bridges: Array[Dictionary] = []
## Road points by square of 32 m: x, z, height, 1 on a bridge.
var _road_squares: Dictionary[Vector2i, PackedVector4Array] = {}
## Points of rivers with water by square of 128 m: x, z, height, distance to the bank.
var _river_squares: Dictionary[Vector2i, PackedVector4Array] = {}


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	var draft := false
	var preview := ""
	var dump := ""
	var only := Rect2i()
	var painting := HERE + "painting.json"
	for argument in OS.get_cmdline_user_args():
		if argument == "--draft":
			draft = true
		elif argument.begins_with("--preview="):
			preview = argument.get_slice("=", 1)
		elif argument.begins_with("--dump="):
			dump = argument.get_slice("=", 1)
		elif argument.begins_with("--only="):
			var place := argument.get_slice("=", 1).split_floats(",")
			only = Rect2i(int(place[0]), int(place[1]), 1, 1)
			if place.size() > 3:
				only = only.expand(Vector2i(int(place[2]) + 1, int(place[3]) + 1))
			draft = true
		elif argument.begins_with("--painting="):
			painting = argument.get_slice("=", 1)
	if draft:
		_coarse_spacing = 16.0
		_coarse_size = 128
		_coarse = 2048

	if not _open_device() or not _read_painting(painting):
		quit(1)
		return
	_say("painting read, %d of %d squares have land" % [_has_land.size(), REGIONS * REGIONS])
	_add_spots()
	_ground = _coarse_map(Pass.SHAPE)
	_say("land shaped")
	_trace_rivers()
	_ground = _coarse_map(Pass.SHAPE)
	_say("%d rivers" % _rivers.size())
	_erode(draft)
	_ground = _coarse_map(Pass.SHAPE)
	_say("eroded")
	_even_towns()
	for plan in Tracks.TRACKS:
		_even_track(plan)
	_ground = _coarse_map(Pass.SHAPE)
	_trace_roads()
	_level_yards()
	for plan in Tracks.TRACKS:
		_trace_track(plan)
	_say("%d roads and %d tracks" % [_roads.size(), _tracks.size()])
	_plan_towns()
	_say("%d streets and %d buildings" % [_towns.streets.size(), _towns.plots.size()])
	if only.has_area():
		for region: Vector2i in _has_land.keys():
			if not only.has_point(region):
				_has_land.erase(region)
		draft = false
	await _build_regions(draft, preview)
	if not draft:
		var paths := MapPaths.new()
		paths.rivers = _rivers
		paths.roads = _roads + _towns.streets + _tracks
		ResourceSaver.save(paths, OUTPUT + "paths.res", ResourceSaver.FLAG_COMPRESS)
		var towns := MapTowns.new()
		towns.plots = _towns.plots
		towns.things = _towns.things
		ResourceSaver.save(towns, OUTPUT + "towns.res", ResourceSaver.FLAG_COMPRESS)
		if not _painted_danger.is_empty():
			var danger := Image.create_from_data(_painting_side, _painting_side, false, Image.FORMAT_L8, _painted_danger)
			ResourceSaver.save(danger, OUTPUT + "danger.res", ResourceSaver.FLAG_COMPRESS)
	if not dump.is_empty():
		_ground = _coarse_map(Pass.SHAPE)
		_dump(dump)
	_say("done")
	_device.free_rid(_painting)
	_device.free_rid(_eroded_buffer)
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
	_eroded_buffer = _device.storage_buffer_create(16)
	return _pipeline.is_valid()


func _load_shader(file: String) -> RID:
	var source := RDShaderSource.new()
	source.source_compute = FileAccess.get_file_as_string(HERE + file)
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
	var roads := _segments(_roads + _towns.streets + _tracks, area.grow(110.0), _spots)
	var bordered := (size + 2) * (size + 2)
	var cells := int(REGION_METRES / 8.0)
	var buffers: Array[RID] = [
		_painting,
		_device.storage_buffer_create(rivers.size(), rivers),
		_device.storage_buffer_create(roads.size(), roads),
		_device.storage_buffer_create(bordered * 4),
		_device.storage_buffer_create(bordered * 48),
		_device.storage_buffer_create(size * size * 4),
		_device.storage_buffer_create(size * size * 4),
		_device.storage_buffer_create(cells * cells * 2 * 16),
	]
	buffers.append(_eroded_buffer)
	var uniform_set := _uniforms(_shader, buffers)

	for step in passes:
		var push := PackedByteArray()
		push.resize(64)
		push.encode_float(0, corner.x)
		push.encode_float(4, corner.y)
		push.encode_float(8, spacing)
		push.encode_s32(12, size)
		push.encode_s32(16, step)
		push.encode_s32(20, _painting_side)
		push.encode_s32(24, rivers.size() / 48 if not _segments_are_empty(rivers) else 0)
		push.encode_s32(28, roads.size() / 48 if not _segments_are_empty(roads) else 0)
		push.encode_float(32, _painting_cell)
		push.encode_float(36, HALF_MAP)
		push.encode_s32(40, _eroded_side)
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
		if buffer != _painting and buffer != _eroded_buffer:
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
					spot.get("paved", 1.0), 0.0, spot["code"], spot.get("keep", 0.12)])
	for path in paths:
		var points: PackedVector3Array = path["points"]
		for i in points.size() - 1:
			var a := points[i]
			var b := points[i + 1]
			var box := Rect2(a.x, a.z, 0.0, 0.0).expand(Vector2(b.x, b.z))
			if not area.intersects(box, true):
				continue
			if path.has("leans"):
				data.append_array([a.x, a.z, a.y, path["width"], b.x, b.z, b.y, path["width"],
						path["leans"][i], path["side"], 6.0, path["leans"][i + 1]])
			elif path.has("widths"):
				data.append_array([a.x, a.z, a.y, path["widths"][i], b.x, b.z, b.y, path["widths"][i + 1],
						float(path["dry"]), 0.0, 0.0, 0.0])
			else:
				var in_air: bool = path["bridge"][i] == 1 and path["bridge"][i + 1] == 1
				data.append_array([a.x, a.z, a.y, path["width"], b.x, b.z, b.y, path["width"],
						float(path["paved"]), float(in_air), 0.0, float(path.has("street"))])
	if data.is_empty():
		data.resize(12) # an empty buffer is not allowed
		data[0] = NAN
	return data.to_byte_array()


func _segments_are_empty(segments: PackedByteArray) -> bool:
	return is_nan(segments.decode_float(0))


# ---------------------------------------------------------------- painting

## Reads what the painter saved and softens it on the graphics card.
func _read_painting(file: String) -> bool:
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	if not saved is Dictionary or not saved.has("cells"):
		printerr("Could not read the painting: ", file)
		return false
	var painted: Dictionary = saved
	_painting_side = int(painted.get("grid", 1000))
	_painting_cell = float(painted.get("cell", 32.0))
	for pin: Dictionary in painted.get("pins", []):
		if pin.get("kind", "") == "bridge":
			_drawn_bridges.append(pin)
	var count := _painting_side * _painting_side
	var biomes := _unpacked(painted["cells"], count)
	var levels := _unpacked(painted.get("high", ""), count)
	if biomes.is_empty():
		printerr("The painting does not have %d squares: " % count, file)
		return false
	_painted_biomes = biomes
	_painted_danger = _unpacked(painted.get("risk", ""), count)
	if levels.is_empty():
		levels.resize(count) # all 0: the biome decides
	var cells := PackedByteArray()
	cells.resize(count * 4)
	var half := _painting_side * _painting_cell / 2.0
	const NEAR := 500.0 # metres of water around the land that belong to it
	for i in count:
		if biomes[i] == 0:
			continue
		cells[i * 4] = biomes[i]
		cells[i * 4 + 1] = levels[i]
		if i % 4 == 0:
			var place := Vector2(i % _painting_side, i / _painting_side) * _painting_cell + Vector2.ONE * (HALF_MAP - half)
			var from := Vector2i(((place - Vector2.ONE * NEAR) / REGION_METRES).floor())
			var to := Vector2i(((place + Vector2.ONE * NEAR) / REGION_METRES).floor())
			for x in range(maxi(from.x, 0), mini(to.x, REGIONS - 1) + 1):
				for z in range(maxi(from.y, 0), mini(to.y, REGIONS - 1) + 1):
					_has_land[Vector2i(x, z)] = true

	var shader := _load_shader("painting.comp")
	var pipeline := _device.compute_pipeline_create(shader)
	_painting = _device.storage_buffer_create(count * 32)
	var buffers: Array[RID] = [
		_device.storage_buffer_create(cells.size(), cells), _device.storage_buffer_create(count * 4), _painting,
	]
	var uniform_set := _uniforms(shader, buffers)
	for mode in 2:
		var push := PackedByteArray()
		push.resize(16)
		push.encode_s32(0, _painting_side)
		push.encode_float(4, _painting_cell)
		push.encode_s32(8, mode)
		var groups := ceili(_painting_side / 8.0)
		var list := _device.compute_list_begin()
		_device.compute_list_bind_compute_pipeline(list, pipeline)
		_device.compute_list_bind_uniform_set(list, uniform_set, 0)
		_device.compute_list_set_push_constant(list, push, push.size())
		_device.compute_list_dispatch(list, groups, groups, 1)
		_device.compute_list_end()
		_device.submit()
		_device.sync()
	_device.free_rid(uniform_set)
	_device.free_rid(buffers[0])
	_device.free_rid(buffers[1])
	_device.free_rid(pipeline)
	_device.free_rid(shader)
	return true


## Turns text such as "500a12c" into 500 zeros and 12 twos. Empty if it does not add up.
func _unpacked(text: String, count: int) -> PackedByteArray:
	var values := PackedByteArray()
	var run := 0
	for code in text.to_ascii_buffer():
		if code >= 48 and code <= 57:
			run = run * 10 + code - 48
			continue
		var part := PackedByteArray()
		part.resize(run)
		part.fill(code - 97)
		values.append_array(part)
		run = 0
	return values if values.size() == count else PackedByteArray()


# ---------------------------------------------------------------- coarse map

## One value for every coarse point: ground heights, or where the ground rises.
func _coarse_map(what: Pass) -> PackedFloat32Array:
	var passes: Array[Pass] = [Pass.SHAPE]
	if what != Pass.SHAPE:
		passes.append(what)
	var rows: Array[PackedByteArray] = []
	rows.resize(_coarse)
	var sea := PackedFloat32Array()
	sea.resize(_coarse_size)
	sea.fill(DEEP if what == Pass.SHAPE else 0.0)
	for z in REGIONS:
		for x in REGIONS:
			if not _has_land.has(Vector2i(x, z)):
				for row in _coarse_size:
					rows[z * _coarse_size + row].append_array(sea.to_byte_array())
				continue
			var maps := _run_region(Vector2i(x, z), _coarse_spacing, _coarse_size, passes)
			var bordered := what == Pass.SHAPE
			var data: PackedByteArray = maps["heights"].to_byte_array() if bordered else maps["control"]
			var stride := _coarse_size + 2 if bordered else _coarse_size
			for row in _coarse_size:
				var from := ((row + 1) * stride + 1 if bordered else row * stride) * 4
				rows[z * _coarse_size + row].append_array(data.slice(from, from + _coarse_size * 4))
	var all := PackedByteArray()
	for row in rows:
		all.append_array(row)
	return all.to_float32_array()


func _erode(draft: bool) -> void:
	var rising := _coarse_map(Pass.RISING)
	# Rivers end at the surface of the sea, so valleys must not be cut below it.
	var start := _ground.duplicate()
	for i in start.size():
		start[i] = maxf(start[i], 0.0)
	var shader := _load_shader("erosion.comp")
	var pipeline := _device.compute_pipeline_create(shader)
	var ground := Image.create_from_data(_coarse, _coarse, false, Image.FORMAT_RF, start.to_byte_array())
	var lift := Image.create_from_data(_coarse, _coarse, false, Image.FORMAT_RF, rising.to_byte_array())
	var heights: Image
	for level in 2 if draft else EROSION_STEPS.size():
		var side := int(2.0 * HALF_MAP / 64.0) << level
		if heights == null:
			heights = _resized(ground, side)
		else:
			heights.resize(side, side, Image.INTERPOLATE_CUBIC)
		heights = _erode_level(shader, pipeline, heights, _resized(ground, side), _resized(lift, side),
				level)
	if heights.get_width() != _coarse:
		heights.resize(_coarse, _coarse, Image.INTERPOLATE_CUBIC)
	var after := heights.get_data().to_float32_array()
	var highest := 0.0
	for i in after.size():
		highest = maxf(highest, after[i])
		after[i] -= start[i]
	_say("highest point %d m" % highest)
	_device.free_rid(_eroded_buffer)
	_eroded_buffer = _device.storage_buffer_create(after.size() * 4, after.to_byte_array())
	_eroded_side = _coarse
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
	var grid := ((place + Vector2(HALF_MAP, HALF_MAP)) / _coarse_spacing).clampf(0.0, _coarse - 1.001)
	var cell := Vector2i(grid)
	var part := grid - Vector2(cell)
	var index := cell.y * _coarse + cell.x
	return lerpf(lerpf(_ground[index], _ground[index + 1], part.x),
			lerpf(_ground[index + _coarse], _ground[index + _coarse + 1], part.x), part.y)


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

		if not plan.has("joins"):
			# The last part is in the sea, where the river would show as a stripe.
			var last_land := line.size() - 1
			while last_land > 2 and _ground_at(line[last_land]) < -3.0:
				last_land -= 1
			line.resize(mini(last_land + 4, line.size()))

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
		# A river that starts on a high rock cuts into it, instead of falling off it.
		for i in range(levels.size() - 2, -1, -1):
			levels[i] = minf(levels[i], levels[i + 1] + STEEPEST_RIVER * SAMPLE)
		levels = _blurred(levels, 14)
		if plan.has("level"):
			levels.fill(plan["level"])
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
		if not plan.get("dry", false):
			for i in points.size():
				var square := Vector2i((line[i] / 128.0).floor())
				var known: PackedVector4Array = _river_squares.get(square, PackedVector4Array())
				known.append(Vector4(line[i].x, line[i].y, levels[i], widths[i]))
				_river_squares[square] = known
		_rivers.append({ "name": plan["name"], "dry": plan.get("dry", false), "points": points, "widths": widths })


func _nearest_point(path: Dictionary, place: Vector2) -> Vector3:
	var best := Vector3(INF, 0.0, INF)
	for point: Vector3 in path["points"]:
		if Vector2(point.x, point.z).distance_squared_to(place) < Vector2(best.x, best.z).distance_squared_to(place):
			best = point
	return best


# ---------------------------------------------------------------- roads

func _trace_roads() -> void:
	# One after the other, so that later roads can use the earlier ones.
	var water := _water_cells()
	var used: Dictionary[Vector2i, bool] = {}
	for plan in Layout.ROADS:
		var router: Router = Router.new()
		router.setup(_ground, _coarse, _coarse_spacing, water, used, plan["points"])
		for route in router.route(plan["points"]):
			_add_road(plan, route)
		router.mark(used)
	for i in _drawn_bridges.size():
		_trace_drawn_bridge(_drawn_bridges[i], "Drawn bridge %d" % (i + 1), water, used)


## A road over a bridge that was drawn in the painter, with a way to the roads on both sides.
func _trace_drawn_bridge(drawn: Dictionary, label: String, water: Dictionary[Vector2i, bool],
		used: Dictionary[Vector2i, bool]) -> void:
	const APPROACH := 32.0
	var ends := PackedVector2Array([Vector2(drawn["x"], drawn["z"]), Vector2(drawn["x2"], drawn["z2"])])
	if not str(drawn.get("text", "")).is_empty():
		label = drawn["text"]
	if _has_bridge(ends[0], ends[1]):
		_say("%s: a road has a bridge there already" % label)
		return
	var way := (ends[1] - ends[0]).normalized()
	ends[0] = _on_land(ends[0], -way)
	ends[1] = _on_land(ends[1], way)
	var line := PackedVector2Array()
	var steps := maxi(ceili(ends[0].distance_to(ends[1]) / Router.CELL), 1)
	for i in steps + 1:
		line.append(ends[0].lerp(ends[1], float(i) / steps))
	for side: int in [0, 1]:
		var outward := way if side == 1 else -way
		var start := ends[side] + outward * APPROACH
		if not _is_dry(start):
			start = ends[side]
		var link := _way_to_roads(start, outward, water, used)
		if link.is_empty():
			_say("%s: no road near (%d, %d)" % [label, start.x, start.y])
			link = [start, start + outward * APPROACH] if _is_dry(start + outward * APPROACH) else [start]
		if start == ends[side]:
			link.remove_at(0)
		if side == 0:
			link.reverse()
			line = link + line
		else:
			line.append_array(link)
	_add_road({ "name": label, "paved": true, "deck": ends }, line)


## If an earlier road crosses on a bridge about here, in about the same direction.
func _has_bridge(from: Vector2, to: Vector2) -> bool:
	const NEAR := 60.0
	for road in _roads:
		var points: PackedVector3Array = road["points"]
		for i in range(1, points.size()):
			if road["bridge"][i] == 0:
				continue
			var here := Vector2(points[i].x, points[i].z)
			if here.distance_to(Geometry2D.get_closest_point_to_segment(here, from, to)) > NEAR:
				continue
			var along := here - Vector2(points[i - 1].x, points[i - 1].z)
			if absf(along.normalized().dot((to - from).normalized())) > 0.75:
				return true
	return false


func _is_dry(place: Vector2) -> bool:
	return _ground_at(place) > 1.2 and _river_at(place).get("gap", 60.0) > 7.0


## The first dry place from here on, or the same place if there is none near.
func _on_land(place: Vector2, way: Vector2) -> Vector2:
	for metres in range(0, 400, 8):
		if _is_dry(place + way * metres):
			return place + way * metres
	return place


## The shortest way from a place to a paved road that stays out of the water, or nothing. It
## sets off in the given direction.
func _way_to_roads(start: Vector2, way: Vector2, water: Dictionary[Vector2i, bool], used: Dictionary[Vector2i, bool]) -> PackedVector2Array:
	const FARTHEST := 5000.0
	var goals: Array[Vector2] = []
	for road in _roads:
		var point := _nearest_point(road, start)
		var goal := Vector2(point.x, point.z)
		if road["paved"] and goal.distance_to(start) < FARTHEST:
			goals.append(goal)
	goals.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return a.distance_squared_to(start) < b.distance_squared_to(start))
	var best := PackedVector2Array()
	var shortest := INF
	for goal in goals.slice(0, 6):
		if goal.distance_to(start) >= shortest:
			break
		var router: Router = Router.new()
		router.setup(_ground, _coarse, _coarse_spacing, water, used, [start, goal])
		var link := router.link(start, goal, way)
		var long := 0.0
		for i in range(1, link.size()):
			long += link[i - 1].distance_to(link[i])
		if not link.is_empty() and long < shortest:
			shortest = long
			best = link
	return best


## Gives a route its heights and bridges, and adds it to the roads.
func _add_road(plan: Dictionary, route: PackedVector2Array) -> void:
	var paved: bool = plan["paved"]
	var line := _smooth_line(route)
	for from_end in 2:
		_join_road(line, from_end == 1)
	var deck: PackedVector2Array = plan.get("deck", PackedVector2Array())
	var heights := PackedFloat32Array()
	var pinned := PackedByteArray()
	var bridge := PackedByteArray()
	for place in line:
		var bed := _ground_at(place)
		var ground := maxf(bed, 1.2)
		var river := _river_at(place)
		var on_bridge := false
		var fixed := false
		if paved and bed < SEA_BRIDGE:
			on_bridge = true
			fixed = true
			ground = SEA_CLEARANCE
		if not river.is_empty():
			if paved and river["gap"] < 7.0:
				on_bridge = true
				fixed = true
				ground = river["level"] + BRIDGE_CLEARANCE
			elif not paved and river["gap"] < 0.0:
				fixed = true
				ground = river["level"] - FORD_DEPTH
		var on_deck := false
		if not deck.is_empty():
			# A drawn bridge goes straight from bank to bank, also over a canyon.
			var near := Geometry2D.get_closest_point_to_segment(place, deck[0], deck[1])
			var part := near.distance_to(deck[0]) / maxf(deck[0].distance_to(deck[1]), 1.0)
			var level := lerpf(maxf(_ground_at(deck[0]), 1.2), maxf(_ground_at(deck[1]), 1.2), part)
			on_deck = near.distance_to(place) < 12.0 and (on_bridge or level > ground + 2.0)
			if on_deck:
				on_bridge = true
				fixed = true
				ground = maxf(ground, level)
		var shared := _road_near(place)
		if shared.is_finite() and not on_deck:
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
		"name": plan["name"], "paved": paved, "points": points, "bridge": bridge,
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

## Hills in towns become low, because streets and houses need even ground.
func _even_towns() -> void:
	for town in Layout.TOWNS:
		var at: Vector2 = town["at"]
		var reach := 350.0 * float(town["size"]) - 30.0
		var sum := 0.0
		var count := 0
		for x in range(-4, 5):
			for z in range(-4, 5):
				var height := _ground_at(at + Vector2(x, z) * reach / 8.0)
				if height > 0.5:
					sum += height
					count += 1
		if count < 20:
			_say("%s is in the sea" % town["name"])
			continue
		_spots.append({ "at": at, "to": at, "reach": reach, "height": sum / count, "code": 5.0 })


## Streets and buildings, and even ground below each building.
func _plan_towns() -> void:
	const CITY := 8
	_towns.roads = _roads
	_towns.ground_at = _ground_at
	_towns.is_dry = _is_dry
	_towns.is_city = func(place: Vector2) -> bool:
		var cell := Vector2i((place / _painting_cell + Vector2.ONE * _painting_side / 2.0).floor())
		return _painted_biomes[cell.y * _painting_side + cell.x] == CITY
	_towns.plan(Layout.TOWNS)
	for plot in _towns.plots:
		var size: Vector2 = plot["size"]
		var along := Basis(Vector3.UP, plot["turn"]) * (Vector3.RIGHT if size.x > size.y else Vector3.BACK)
		var reach := minf(size.x, size.y) / 2.0
		var half := Vector2(along.x, along.z) * maxf(maxf(size.x, size.y) / 2.0 - reach, 0.1)
		_spots.append({
			"at": plot["middle"] - half, "to": plot["middle"] + half, "reach": reach * 1.25,
			"height": plot["at"].y - 0.1, "code": 7.0, "paved": 0.0,
		})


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


# ---------------------------------------------------------------- dirt bike tracks

## The middle of a track, a point about every 2 m, without its height over the ground. Each
## point also has how high the jumps are there and how steep the track leans.
func _track_line(plan: Dictionary) -> Dictionary:
	var place: Vector2 = plan["at"]
	var heading := deg_to_rad(plan["heading"])
	var line := PackedVector2Array([place])
	var lift := PackedFloat32Array([0.0])
	var leans := PackedFloat32Array([0.0])
	for piece: Dictionary in plan["pieces"]:
		if piece.has("straight"):
			var metres: float = piece["straight"]
			var way := Vector2(sin(heading), -cos(heading))
			var steps := roundi(metres / TRACK_SAMPLE)
			for i in range(1, steps + 1):
				line.append(place + way * metres * i / steps)
				lift.append(_jump_height(piece["jumps"], metres * i / steps))
				leans.append(0.0)
			place += way * metres
			continue
		var turn := deg_to_rad(piece["turn"])
		var to_middle: Vector2 = Vector2(cos(heading), sin(heading)) * float(piece["radius"]) * signf(turn)
		var steps := maxi(3, roundi(absf(turn) * float(piece["radius"]) / TRACK_SAMPLE))
		for i in range(1, steps + 1):
			line.append(place + to_middle - to_middle.rotated(turn * i / steps))
			lift.append(0.0)
			leans.append(-float(piece["bank"]) * signf(turn))
		place = line[-1]
		heading += turn
	# The lean comes and goes over about 12 m.
	return { "line": line, "lift": lift, "leans": _blurred_loop(leans, 3) }


## How high the jumps of a straight are, a number of metres from where it starts.
func _jump_height(jumps: Array, metres: float) -> float:
	for jump: Dictionary in jumps:
		var x: float = metres - jump["at"]
		if x <= 0.0:
			continue
		var height: float = jump["height"]
		if jump["kind"] == Tracks.Jump.ROLLERS:
			if x < jump["count"] * jump["length"]:
				return height * (0.5 - 0.5 * cos(TAU * x / jump["length"]))
			continue
		var top: float = x - jump["up"]
		var down: float = top - jump["top"]
		if top < 0.0:
			return height * pow(x / jump["up"], 1.5) # steepest at the end, which throws the bike up
		if down < 0.0:
			if jump["kind"] == Tracks.Jump.TABLE:
				return height
			const WALL := 6.0
			return maxf(jump["floor"], height - (height - jump["floor"]) * minf(top, -down) / WALL)
		if down < jump["down"]:
			return height * (0.5 + 0.5 * cos(PI * down / jump["down"]))
	return 0.0


## Averages each point of a loop with its neighbours, so many times.
func _blurred_loop(values: PackedFloat32Array, times: int) -> PackedFloat32Array:
	var count := values.size() - 1 # the last point is the first one again
	for pass_ in times:
		var before := values.duplicate()
		for i in count:
			values[i] = (before[posmod(i - 1, count)] + 2.0 * before[i] + before[(i + 1) % count]) / 4.0
		values[count] = values[0]
	return values


## Lowers the dunes below a track, and keeps trees and rocks off it.
func _even_track(plan: Dictionary) -> void:
	var line: PackedVector2Array = _track_line(plan)["line"]
	var box := Rect2(line[0], Vector2.ZERO)
	for place in line:
		box = box.expand(place)
	var half := minf(box.size.x, box.size.y) / 2.0
	var long := (box.size / 2.0 - Vector2(half, half)).max(Vector2.ZERO)
	var sum := 0.0
	for place in line:
		sum += _ground_at(place)
	_spots.append({
		"at": box.get_center() - long, "to": box.get_center() + long, "reach": (half + 15.0) / 0.6,
		"height": sum / line.size(), "code": 5.0, "keep": plan["keep"],
	})
	for i in range(0, line.size(), 15):
		_spots.append({
			"at": line[i], "to": line[mini(i + 15, line.size() - 1)], "reach": plan["half_width"] + 9.0,
			"height": 0.0, "code": 2.0,
		})


## Lays a track on the ground with its jumps, and adds it to the tracks.
func _trace_track(plan: Dictionary) -> void:
	var shape := _track_line(plan)
	var line: PackedVector2Array = shape["line"]
	var heights := PackedFloat32Array()
	for place in line:
		heights.append(_ground_at(place))
	heights = _blurred_loop(heights, 160)
	var points := PackedVector3Array()
	for i in line.size():
		points.append(Vector3(line[i].x, heights[i] + shape["lift"][i] + 0.3, line[i].y))
	var bridge := PackedByteArray()
	bridge.resize(line.size())
	_tracks.append({
		"name": plan["name"], "paved": false, "points": points, "bridge": bridge, "leans": shape["leans"],
		"width": plan["half_width"], "side": plan["side"], "start": START_LINE,
	})
	_level_start(line[START_LINE], deg_to_rad(plan["heading"]), points[START_LINE].y, plan["half_width"])


## Even ground beside a start line: on the left for a scoreboard, on the right for the post
## of a gate.
func _level_start(start: Vector2, heading: float, height: float, half_width: float) -> void:
	var way := Vector2(sin(heading), -cos(heading))
	var left := Vector2(way.y, -way.x)
	for side: Array in [[left * (half_width + 6.0), 6.0, 14.0, 7.5], [-left * (half_width + 3.0), 3.0, 3.0, 3.0]]:
		for code: float in [0.0, 2.0]:
			_spots.append({
				"at": start + side[0] - way * side[1], "to": start + side[0] + way * side[2], "reach": side[3] + code * 3.0,
				"height": height, "code": code, "paved": 0.0,
			})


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


## The closest river with water as { gap, level }, with gap the distance to its bank, or
## empty when there is none within 60 m.
func _river_at(place: Vector2) -> Dictionary:
	var best := {}
	var square := Vector2i((place / 128.0).floor())
	for x in range(-1, 2):
		for z in range(-1, 2):
			for point in _river_squares.get(square + Vector2i(x, z), PackedVector4Array()):
				var gap: float = Vector2(point.x, point.y).distance_to(place) - point.w
				if gap < best.get("gap", 60.0):
					best = { "gap": gap, "level": point.z }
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
	var spacing := _coarse_spacing if draft else SPACING
	var size := _coarse_size if draft else REGION_SIZE
	var names := PackedStringArray()
	for type in ScatterTypes.LIST:
		names.append(type.get("name", ""))
	var picture := Image.create_empty(_coarse, _coarse, false, Image.FORMAT_RGB8)
	picture.fill(Color("16394f"))
	# Every region sorts its plants into a FoliageSquare of its own.
	var tiles: Array[FoliageSquare] = []
	tiles.resize(REGIONS * REGIONS)
	var jobs: Array[int] = []
	var folder := OUTPUT + "terrain"
	if not draft:
		DirAccess.make_dir_recursive_absolute(folder)
		DirAccess.make_dir_recursive_absolute(OUTPUT + "plants")

	for z in REGIONS:
		for x in REGIONS:
			var region := Vector2i(x, z)
			if not _has_land.has(region):
				continue
			var maps := _run_region(region, spacing, size, [Pass.SHAPE, Pass.PAINT, Pass.SCATTER])
			var finish := func() -> void:
				if not preview.is_empty():
					_draw_preview(picture, region, maps, size)
				var plants := _sort_scatter(region, maps["scatter"], names)
				tiles[region.y * REGIONS + region.x] = plants
				if not draft:
					_save_region(folder, region, maps)
					ResourceSaver.save(plants, "%splants/%d_%d.res" % [OUTPUT, region.x, region.y],
							ResourceSaver.FLAG_COMPRESS)
			jobs.append(WorkerThreadPool.add_task(finish, true))
			# Only a few regions at a time, because each one is large.
			if jobs.size() >= 8:
				WorkerThreadPool.wait_for_task_completion(jobs.pop_front())
	for job in jobs:
		WorkerThreadPool.wait_for_task_completion(job)
	_say("regions built")

	var total := 0
	for plants in tiles:
		if plants != null:
			total += plants.items.size() / FoliageSquare.BYTES
	_say("%d trees, bushes and rocks" % total)
	if not preview.is_empty():
		await process_frame # the parts are put together at the end of a frame
		_draw_paths(picture)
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


## The plants of one region, sorted by tile. foliage.gd shows them.
func _sort_scatter(region: Vector2i, found: PackedFloat32Array, names: PackedStringArray) -> FoliageSquare:
	var own: Array[PackedByteArray] = []
	own.resize(FoliageSquare.TILES * FoliageSquare.TILES)
	for i in range(0, found.size(), 4):
		var kind := int(found[i + 3])
		if kind == 0:
			continue
		var place := Vector2(found[i], found[i + 1]) + Vector2(HALF_MAP, HALF_MAP) - Vector2(region) * REGION_METRES
		var tile := Vector2i(place / FoliageSquare.TILE).clampi(0, FoliageSquare.TILES - 1)
		var within := (place - Vector2(tile) * FoliageSquare.TILE) / FoliageSquare.TILE * 65535.0
		var item := PackedByteArray()
		item.resize(FoliageSquare.BYTES)
		item.encode_u16(0, clampi(int(within.x), 0, 65535))
		item.encode_u16(2, clampi(int(within.y), 0, 65535))
		item.encode_u16(4, clampi(roundi((found[i + 2] - FoliageSquare.LOWEST) / FoliageSquare.HEIGHT_STEP), 0, 65535))
		item.encode_u8(6, kind)
		item.encode_u8(7, clampi(int(fmod(found[i + 3], 1.0) * 256.0), 0, 255))
		own[tile.y * FoliageSquare.TILES + tile.x].append_array(item)
	var square := FoliageSquare.new()
	square.kinds = names
	for tile in own:
		square.starts.append(square.items.size() / FoliageSquare.BYTES)
		square.items.append_array(tile)
	square.starts.append(square.items.size() / FoliageSquare.BYTES)
	return square


## The map from above, lit from the north west, one pixel for each coarse point.
func _draw_preview(picture: Image, region: Vector2i, maps: Dictionary, size: int) -> void:
	var step := size / _coarse_size
	var stride := size + 2
	var heights: PackedFloat32Array = maps["heights"]
	var control: PackedByteArray = maps["control"]
	var tint: PackedByteArray = maps["tint"]
	var metres := REGION_METRES / size
	var sun := Vector3(-0.5, 0.75, -0.43).normalized()
	var own := Image.create_empty(_coarse_size, _coarse_size, false, Image.FORMAT_RGB8)
	for z in _coarse_size:
		for x in _coarse_size:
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
	picture.blit_rect.call_deferred(own, Rect2i(0, 0, _coarse_size, _coarse_size), region * _coarse_size)


## Writes heights.bin, 4 bytes for each coarse point from the north west, and paths.json.
func _dump(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	FileAccess.open(folder.path_join("heights.bin"), FileAccess.WRITE).store_buffer(_ground.to_byte_array())
	var all := { "side": _coarse, "spacing": _coarse_spacing, "rivers": [], "roads": [] }
	for river in _rivers:
		all["rivers"].append({ "name": river["name"], "points": _plain(river["points"]), "widths": Array(river["widths"]) })
	for road in _roads + _tracks:
		all["roads"].append({ "name": road["name"], "paved": road["paved"], "points": _plain(road["points"]),
				"bridge": Array(road["bridge"]) })
	all["streets"] = _towns.streets.map(func(street: Dictionary) -> Array: return _plain(street["points"]))
	all["plots"] = _towns.plots.map(func(plot: Dictionary) -> Array:
		return [plot["what"], plot["town"], plot["middle"].x, plot["middle"].y, plot["turn"], plot["size"].x, plot["size"].y, plot["at"].y])
	all["things"] = _towns.things.map(func(thing: Dictionary) -> Array: return [thing["what"], thing["at"].x, thing["at"].y, thing["at"].z])
	FileAccess.open(folder.path_join("paths.json"), FileAccess.WRITE).store_string(JSON.stringify(all))


func _plain(points: PackedVector3Array) -> Array:
	var list := []
	for point in points:
		list.append([snappedf(point.x, 0.1), snappedf(point.y, 0.1), snappedf(point.z, 0.1)])
	return list


func _draw_paths(picture: Image) -> void:
	for river in _rivers:
		for i in river["points"].size():
			var point: Vector3 = river["points"][i]
			var wide := maxi(2, roundi(2.0 * river["widths"][i] / _coarse_spacing))
			var pixel := Vector2i((Vector2(point.x, point.z) + Vector2(HALF_MAP, HALF_MAP)) / _coarse_spacing)
			picture.fill_rect(Rect2i(pixel - Vector2i.ONE * (wide / 2), Vector2i(wide, wide)), Color("3f86a5"))
	for plot in _towns.plots:
		var pixel := Vector2i((plot["middle"] + Vector2(HALF_MAP, HALF_MAP)) / _coarse_spacing)
		picture.fill_rect(Rect2i(pixel, Vector2i.ONE * (1 if plot["what"] == "house" else 2)), Color("5b3a34"))
	for road in _roads + _towns.streets + _tracks:
		var points: PackedVector3Array = road["points"]
		for i in points.size() - 1:
			var parts := maxi(ceili(points[i].distance_to(points[i + 1]) / 5.0), 1)
			for part in parts:
				var place := points[i].lerp(points[i + 1], float(part) / parts)
				var pixel := Vector2i((Vector2(place.x, place.z) + Vector2(HALF_MAP, HALF_MAP)) / _coarse_spacing)
				var colour := Color("f4d35e") if road["paved"] else Color("e8e0d0")
				if road["bridge"][i] == 1:
					colour = Color("e4572e")
				elif road.has("street"):
					colour = Color("d9d4c7")
				picture.fill_rect(Rect2i(pixel, Vector2i(2, 2) if road["paved"] and not road.has("street") else Vector2i.ONE), colour)
