class_name Graphics
extends Node
## Keeps the video settings of this PC, saves them, and applies them to the game.
##
## It knows no other module. A level hands over what there is to change with show_in, and
## listens to trees_changed and grass_changed. Nothing here goes over the network.

## How far trees keep their detailed models and how far grass goes, as a part of normal.
signal trees_changed(part: float)
signal grass_changed(part: float)
## Any setting changed, so that a menu can show it.
signal changed

const SECTION := "video"
const FRAME_LIMITS: Array[int] = [0, 30, 60, 90, 120, 144]
const SCALES: Array[float] = [0.59, 0.67, 0.77, 1.0]
const SMOOTHING: Array[Viewport.MSAA] = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
## For Low and Medium: how far shadows reach in metres, where each layer of them ends as a
## part of that, and the size of their picture. High is how the lights were made.
const SHADOWS: Dictionary[int, Dictionary] = {
	1: { "reach": 120.0, "mode": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "ends": [0.2, 0.5, 0.8], "size": 2048 },
	2: { "reach": 250.0, "mode": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "ends": [0.1, 0.3, 0.6], "size": 4096 },
}
const SHADOW_PARTS: Array[StringName] = [
	&"shadow_enabled", &"directional_shadow_max_distance", &"directional_shadow_mode",
	&"directional_shadow_split_1", &"directional_shadow_split_2", &"directional_shadow_split_3",
	&"directional_shadow_blend_splits", &"light_angular_distance", &"shadow_contact_shadows_allow",
]
const GROUND_LEVELS: Array[int] = [0, 3, 6]
const GRASS: Array[float] = [0.0, 0.3, 0.5, 1.0]
const TREES: Array[float] = [0.6, 0.8, 1.0]
## Marks a camera whose view was widened or narrowed: how it was, and what it became.
const VIEW_MARK := &"video_view"

## Where the settings are saved.
var path := "user://video.cfg"
## The place in the list of choices for every setting in VideoOptions.
var values: Dictionary[StringName, int] = VideoOptions.start_values()
## How many degrees you see from left to right on a 16:9 screen, standing still.
var view := VideoOptions.START_VIEW

var _environment: Environment
var _terrain: Node
## The lights with a shadow, each with how it was made.
var _lights: Dictionary[DirectionalLight3D, Dictionary] = {}


func _ready() -> void:
	# After the player's camera, which sets its own view every frame.
	process_priority = 100
	read()
	for option in values:
		_apply(option)


func _process(_delta: float) -> void:
	_widen(get_viewport().get_camera_3d())


## Gives it a level to work on, and applies everything to it. [param terrain] is a Terrain3D.
func show_in(environment: Environment, lights: Array[DirectionalLight3D], terrain: Node) -> void:
	_environment = environment
	_terrain = terrain
	_lights.clear()
	for light in lights:
		var made := {}
		for part in SHADOW_PARTS:
			made[part] = light.get(part)
		_lights[light] = made
	for option in values:
		_apply(option)


## The level is gone, so there is nothing left to change but the window.
func leave() -> void:
	_environment = null
	_terrain = null
	_lights.clear()


func set_value(option: StringName, value: int) -> void:
	values[option] = clampi(value, 0, VideoOptions.LIST[option]["choices"].size() - 1)
	_apply(option)
	write()
	changed.emit()


func set_view(degrees: float) -> void:
	view = clampf(degrees, VideoOptions.NARROWEST, VideoOptions.WIDEST)
	write()
	changed.emit()


func use_preset(number: int) -> void:
	var wanted := VideoOptions.preset(number)
	for option in wanted:
		if values[option] != wanted[option]:
			values[option] = wanted[option]
			_apply(option)
	write()
	changed.emit()


## The preset that fits all values, or -1 when the player made their own mix.
func current_preset() -> int:
	for number in VideoOptions.PRESETS.size():
		var wanted := VideoOptions.preset(number)
		if wanted.keys().all(func(option: StringName) -> bool: return values[option] == wanted[option]):
			return number
	return -1


# ---------------------------------------------------------------- saving

func write() -> void:
	var file := ConfigFile.new()
	file.set_value(SECTION, "version", VideoOptions.VERSION)
	file.set_value(SECTION, "view", view)
	for option in values:
		file.set_value(SECTION, option, values[option])
	var problem := file.save(path)
	if problem != OK:
		push_warning("The video settings could not be saved: %s" % error_string(problem))


## Anything missing or impossible in the file stays as it was.
func read() -> void:
	var file := ConfigFile.new()
	if not FileAccess.file_exists(path) or file.load(path) != OK:
		return
	if file.get_value(SECTION, "version", 0) != VideoOptions.VERSION:
		return
	var degrees: Variant = file.get_value(SECTION, "view", view)
	if degrees is float and is_finite(degrees):
		view = clampf(degrees, VideoOptions.NARROWEST, VideoOptions.WIDEST)
	for option in values:
		var value: Variant = file.get_value(SECTION, option, values[option])
		if value is int and value >= 0 and value < VideoOptions.LIST[option]["choices"].size():
			values[option] = value


# ---------------------------------------------------------------- applying

func _apply(option: StringName) -> void:
	var value := values[option]
	match option:
		&"window":
			_apply_window(value == 1)
		&"vsync":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if value == 1 else DisplayServer.VSYNC_DISABLED)
		&"frame_limit":
			Engine.max_fps = FRAME_LIMITS[value]
		&"scale", &"smoothing":
			_apply_resolution()
		&"shadows":
			for light in _lights:
				_apply_shadows(light, value)
			RenderingServer.directional_shadow_atlas_set_size(
					SHADOWS[value]["size"] if SHADOWS.has(value)
					else int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size")),
					ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/16_bits"))
		&"occlusion":
			if _environment != null:
				_environment.ssao_enabled = value == 1
		&"fog":
			if _environment != null:
				_environment.volumetric_fog_enabled = value == 1
		&"ground":
			if _terrain != null and _terrain.get(&"tessellation_level") != GROUND_LEVELS[value]:
				_terrain.set(&"tessellation_level", GROUND_LEVELS[value])
		&"grass":
			grass_changed.emit(GRASS[value])
		&"trees":
			trees_changed.emit(TREES[value])


## A window that somebody made larger stays as it is.
func _apply_window(full: bool) -> void:
	var is_full := DisplayServer.window_get_mode() in [
			DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if full != is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)


func _apply_resolution() -> void:
	var screen := get_viewport()
	var size := SCALES[values[&"scale"]]
	screen.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if size < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	screen.scaling_3d_scale = size
	screen.msaa_3d = SMOOTHING[values[&"smoothing"]] if size >= 1.0 else Viewport.MSAA_DISABLED


func _apply_shadows(light: DirectionalLight3D, value: int) -> void:
	for part in SHADOW_PARTS:
		light.set(part, _lights[light][part])
	if value == 0:
		light.shadow_enabled = false
	elif SHADOWS.has(value):
		var wanted := SHADOWS[value]
		light.directional_shadow_max_distance = minf(wanted["reach"], light.directional_shadow_max_distance)
		light.directional_shadow_mode = wanted["mode"]
		light.directional_shadow_split_1 = wanted["ends"][0]
		light.directional_shadow_split_2 = wanted["ends"][1]
		light.directional_shadow_split_3 = wanted["ends"][2]
		light.directional_shadow_blend_splits = false
		light.light_angular_distance = 0.0
		light.shadow_contact_shadows_allow = false


## Adds the difference between the chosen view and the normal one to what the camera wants,
## so it still widens with speed. A camera that does not set its own view each frame keeps
## the value from here, and the mark says how it was.
func _widen(camera: Camera3D) -> void:
	if camera == null:
		return
	var mark: Vector2 = camera.get_meta(VIEW_MARK, Vector2(camera.fov, INF))
	var own := mark.x if camera.fov == mark.y else camera.fov
	camera.fov = clampf(own + _up_and_down(view) - _up_and_down(VideoOptions.START_VIEW), 10.0, 150.0)
	camera.set_meta(VIEW_MARK, Vector2(own, camera.fov))


## Cameras measure their view from top to bottom.
func _up_and_down(degrees: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(degrees) / 2.0) * 9.0 / 16.0))
