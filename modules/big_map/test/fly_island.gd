extends Node3D
## Flies over the island, with only the ground and the plants around the camera loaded. Needs
## the files that build/build_map.gd makes. WASD and the mouse, Space and Ctrl for up and
## down, Shift for fast, Esc to free the mouse. Number keys 1 to 9 jump to a town.
##
## For a picture, add arguments after --:
##   --picture=<file.png>   saves one picture and stops
##   --at=100,-6500         metres from the centre, east and south
##   --look=180,-5          which way, 0 is north and 90 is east, and how far up
##   --up=3                 metres above the ground
##   --hour=12

const DATA := "res://modules/big_map/data/"
const Layout := preload("res://modules/big_map/build/layout.gd")

var _options: Dictionary[String, String] = {}
var _ground := GroundStream.new()
var _plants := Foliage.new()
var _camera := FlyCamera.new()
var _up := 3.0
var _placed := false
var _frames := 0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		_options[argument.trim_prefix("--").get_slice("=", 0)] = argument.get_slice("=", 1)
	if not ResourceLoader.exists(DATA + "paths.res"):
		push_error("Build the island first: see modules/big_map/README.md")
		return
	var climate: Climate = preload("res://modules/climate/climate.tscn").instantiate()
	climate.hour = float(_options.get("hour", "12"))
	add_child(climate)
	_ground.folder = DATA + "terrain"
	_ground.assets = preload("res://modules/art/ground/ground.tres")
	_ground.material = preload("res://modules/art/ground/ground_material.tres")
	_ground.world_squares = 16
	_ground.files_across = 16
	_ground.origin = Vector2i(8, 8)
	_ground.moves_back = false
	_plants.folder = DATA + "plants"
	_ground.square_shown.connect(func(square: Vector2i) -> void:
		_plants.show_square(square, _ground.file_square(square), _ground.corner_of(square)))
	_ground.square_dropped.connect(_plants.drop_square)
	var water := Node3D.new()
	water.set_script(preload("res://modules/world/water.gd"))
	water.paths = load(DATA + "paths.res")
	var at: PackedStringArray = _options.get("at", "0,0").split(",")
	var look: PackedStringArray = _options.get("look", "0,0").split(",")
	_up = float(_options.get("up", "3"))
	_camera.far = 20000.0
	_camera.position = Vector3(float(at[0]), 300.0, float(at[1]))
	_camera.rotation_degrees = Vector3(float(look[1]), -float(look[0]), 0.0)
	add_child(_camera)
	_camera.make_current()
	add_child(_plants)
	add_child(_ground)
	add_child(water)
	if _options.has("picture"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		# Nothing is drawn while it loads, so a PC without a graphics card can do it too.
		RenderingServer.render_loop_enabled = false


func _process(_delta: float) -> void:
	if not _placed:
		_place()
	elif _options.has("picture") and _ground.is_settled() and _plants.is_settled():
		_frames += 1
		RenderingServer.render_loop_enabled = true
		if _frames == 6:
			_save()


## Puts the camera on the ground as soon as the ground is there.
func _place() -> void:
	var height := _ground.ground_height(_camera.position)
	if not is_nan(height):
		_camera.position.y = maxf(height, 0.0) + _up
		_placed = true


func _save() -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_options["picture"])
	get_tree().quit()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode >= KEY_1 and key.keycode <= KEY_9:
		var town := Layout.TOWNS[key.keycode - KEY_1]
		_camera.position = Vector3(town["at"].x, 300.0, town["at"].y)
		_up = 30.0
		_placed = false
