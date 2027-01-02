class_name MapScreen
extends CanvasLayer
## The map, opened with M. It shows where you are and which way you face. The mouse wheel
## zooms, dragging moves it. Put map_screen.tscn in a level, and set the picture and
## [member marks].

const MAX_ZOOM := 12.0
const ZOOM_STEP := 1.25
## Free space around the whole map, in pixels.
const MARGIN := 24.0
const ME := Color(0.1, 0.45, 1.0)
const OTHER := Color(0.93, 0.7, 0.42)
const DARK := Color(0.1, 0.09, 0.07)
const LETTERS := 18
## Points up, which is north on the map. The place itself is at 0, 0.
const ARROW: PackedVector2Array = [Vector2(0, -19), Vector2(13, 14), Vector2(0, 7), Vector2(-13, 14)]

## The map from above, north up.
@export var picture: Texture2D
## How far the picture reaches from the middle of the world to each side, in metres.
@export var half_size := 8192.0

## Returns what to show on the map, as a list of { "name": String, "place": Vector3,
## "facing": Vector3 }. The first one is the player on this PC and gets an arrow.
var marks := Callable()

## 1 shows the whole map.
var _zoom := 1.0
## Which part of the picture is in the middle of the screen, from 0 to 1.
var _middle := Vector2(0.5, 0.5)

@onready var _window: Control = $Window
@onready var _view: Control = $Window/View


func _ready() -> void:
	_window.hide()
	_view.draw.connect(_draw_map)
	_view.gui_input.connect(_on_view_input)


## Before everything else, so that no key does anything in the game behind the map.
func _input(event: InputEvent) -> void:
	if not _window.visible:
		if event.is_action_pressed("map") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			open()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("test_menu"):
		# The test menu takes over the mouse.
		close()
	elif event is InputEventKey:
		if event.is_action_pressed("map") or event.is_action_pressed("pause"):
			close()
		elif event.is_action_pressed("jump"):
			_find_me()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if _window.visible:
		_view.queue_redraw()


func open() -> void:
	_window.show()
	_find_me()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	_window.hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _find_me() -> void:
	var all := _all_marks()
	if not all.is_empty():
		_middle = _on_picture(all[0]["place"])
	_keep_on_screen()


func _on_view_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_middle -= event.relative / _side()
		_keep_on_screen()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_at(event.position, ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_at(event.position, 1.0 / ZOOM_STEP)


## What is under the mouse stays there.
func _zoom_at(at: Vector2, change: float) -> void:
	var under := (at - _corner()) / _side()
	_zoom = clampf(_zoom * change, 1.0, MAX_ZOOM)
	_middle = under - (at - _view.size / 2.0) / _side()
	_keep_on_screen()


## The middle of the screen always shows a piece of the map.
func _keep_on_screen() -> void:
	_middle = Vector2(0.5, 0.5) if _zoom <= 1.0 else _middle.clampf(0.0, 1.0)


## How long each side of the picture is on the screen, in pixels.
func _side() -> float:
	return maxf(minf(_view.size.x, _view.size.y) - MARGIN * 2.0, 1.0) * _zoom


## Where the top left of the picture is on the screen.
func _corner() -> Vector2:
	return _view.size / 2.0 - _middle * _side()


func _on_picture(place: Vector3) -> Vector2:
	return Vector2(place.x, place.z) / (half_size * 2.0) + Vector2(0.5, 0.5)


func _all_marks() -> Array[Dictionary]:
	return marks.call() if marks.is_valid() else []


func _draw_map() -> void:
	var map := Rect2(_corner(), Vector2.ONE * _side())
	_view.draw_texture_rect(picture, map, false)
	var all := _all_marks()
	# The player is drawn last, on top of the others.
	for i in range(all.size() - 1, -1, -1):
		var at := map.position + _on_picture(all[i]["place"]) * map.size
		if i == 0:
			_draw_arrow(at, all[i]["facing"])
		else:
			_view.draw_circle(at, 9.0, DARK, true, -1.0, true)
			_view.draw_circle(at, 7.5, Color.WHITE, true, -1.0, true)
			_view.draw_circle(at, 5.5, OTHER, true, -1.0, true)
			_draw_name(at, all[i]["name"])


func _draw_arrow(at: Vector2, facing: Vector3) -> void:
	var turned := Transform2D(Vector2.UP.angle_to(Vector2(facing.x, facing.z)), at) * ARROW
	var edge := turned + PackedVector2Array([turned[0], turned[1]])
	_view.draw_polyline(edge, DARK, 8.0, true)
	_view.draw_polyline(edge, Color.WHITE, 5.0, true)
	_view.draw_colored_polygon(turned, ME)


func _draw_name(at: Vector2, text: String) -> void:
	var font := _view.get_theme_default_font()
	var start := at + Vector2(16.0, LETTERS * 0.35)
	_view.draw_string_outline(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS, 6, DARK)
	_view.draw_string(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS)
