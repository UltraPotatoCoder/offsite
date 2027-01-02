extends Node3D
## Flies over the island, with only the ground and the plants around the camera loaded. Needs
## the files that build/build_map.gd makes. WASD and the mouse, Space and Ctrl for up and
## down, Shift for fast, Esc to free the mouse. The number keys are in places.gd.
##
## For a picture, add arguments after --:
##   --picture=<file.png>   saves one picture and stops
##   --at=100,-6500         metres from the centre, east and south
##   --look=180,-5          which way, 0 is north and 90 is east, and how far up
##   --up=3                 metres above the ground
##   --hour=12

const Places := preload("res://modules/big_map/test/places.gd")

var _options: Dictionary[String, String] = {}
var _island := Island.new()
var _camera := FlyCamera.new()
var _up := 3.0
var _placed := false
var _frames := 0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		_options[argument.trim_prefix("--").get_slice("=", 0)] = argument.get_slice("=", 1)
	if not Island.is_built():
		push_error("Build the island first: see modules/big_map/README.md")
		return
	var climate: Climate = preload("res://modules/climate/climate.tscn").instantiate()
	climate.hour = float(_options.get("hour", "12"))
	add_child(climate)
	var start := Places.all()[0]
	var at: PackedStringArray = _options.get("at", "%d,%d" % [start.x, start.y]).split(",")
	var look: PackedStringArray = _options.get("look", "%d,0" % start.z).split(",")
	_up = float(_options.get("up", "3"))
	_camera.far = 20000.0
	_camera.position = Vector3(float(at[0]), 300.0, float(at[1]))
	_camera.rotation_degrees = Vector3(float(look[1]), -float(look[0]), 0.0)
	add_child(_camera)
	_camera.make_current()
	add_child(_island)
	if _options.has("picture"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		# Nothing is drawn while it loads, so a PC without a graphics card can do it too.
		RenderingServer.render_loop_enabled = false


func _process(_delta: float) -> void:
	if not _placed:
		_place()
	elif _options.has("picture") and _island.is_settled():
		_frames += 1
		RenderingServer.render_loop_enabled = true
		if _frames == 6:
			_save()


## Puts the camera on the ground as soon as the ground is there.
func _place() -> void:
	var height := _island.ground.ground_height(_camera.position)
	if not is_nan(height):
		_camera.position.y = maxf(height, 0.0) + _up
		_placed = true


func _save() -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_options["picture"])
	get_tree().quit()


func _unhandled_key_input(event: InputEvent) -> void:
	var number := Places.asked_for(event)
	if number >= 0:
		var place := Places.all()[number]
		_camera.position = Vector3(place.x, 300.0, place.y)
		_camera.rotation_degrees = Vector3(0.0, -place.z, 0.0)
		_up = 3.0 if number == 0 else 30.0
		_placed = false
