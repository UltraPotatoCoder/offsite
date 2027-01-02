class_name TimeBoard
extends Node3D
## The scoreboard beside a start line: the name of the track, and the four best riders with
## their best time. It stands on 0 and faces +z. Its letters are one small mesh, which is
## only made again when a time changes.

const Letters := preload("res://modules/places/kit/letters.gd")
const ROWS := 4
## Where the title and the screen of the race_board blueprint are, in metres.
const FRONT := 0.2
const TITLE_MIDDLE := 4.72
const TITLE_HEIGHT := 0.5
const WIDTH := 5.3
const FIRST_ROW := 3.5
const ROW_STEP := 0.58
const ROW_HEIGHT := 0.36
const NAME_AT := 0.62
## The room for a name, in metres, and its most letters.
const NAME_WIDTH := 2.75
const NAME_LETTERS := 12
## The board only has plain letters.
const PLAIN: Dictionary[String, String] = {
	"ÀÁÂÃÄÅ": "A", "ÈÉÊË": "E", "ÌÍÎÏ": "I", "ÒÓÔÕÖØ": "O", "ÙÚÛÜ": "U", "Ç": "C", "Ñ": "N", "Ý": "Y", "_": " ",
}
const SEEN_FROM := 180.0

## Where you can stand to change your name.
const REACH := Vector3(6.0, 2.0, 3.0)

const TITLE := Color("f1e9d8")
const BEST := Color("fff3c4")
const LIT := Color("ffb02e")
## A row that is still free.
const UNLIT := Color("5c4220")

## To change your name with E.
var handle := Interactable.new()
## What it shows now.
var rows: Array[Dictionary] = []

var _screen := _add_layer(true)
var _title := _add_layer(false)


func _init() -> void:
	handle.text = "Change your name"
	handle.prompt_position = Vector3(0.0, 0.0, 0.0)
	handle.position = Vector3(0.0, 1.1, REACH.z / 2.0)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = REACH
	handle.add_child(shape)
	add_child(handle)
	show_rows([])


## Turns any name into one that the board can write. Empty when nothing of it is left.
static func as_name(text: String) -> String:
	var found := ""
	for letter in text.left(NAME_LETTERS * 4).to_upper():
		for accented in PLAIN:
			if letter in accented:
				letter = PLAIN[accented]
		if letter == " " or Letters.STROKES.has(letter):
			found += letter
	return found.strip_edges().left(NAME_LETTERS).strip_edges()


func show_title(text: String) -> void:
	var surface := _start()
	var unit := minf(TITLE_HEIGHT / 5.0, WIDTH / _units(text))
	_write(surface, text, -_units(text) * unit / 2.0, TITLE_MIDDLE - unit * 2.5, unit, TITLE)
	_title.mesh = surface.commit()


## Each row is { "name": String, "seconds": float }, the fastest first.
func show_rows(new_rows: Array[Dictionary]) -> void:
	rows = new_rows
	var surface := _start()
	var unit := ROW_HEIGHT / 5.0
	for i in ROWS:
		var is_taken := i < rows.size()
		var colour := UNLIT if not is_taken else BEST if i == 0 else LIT
		var rider: String = rows[i]["name"] if is_taken else "------"
		var time := LapClock.as_text(rows[i]["seconds"]) if is_taken else "-:--.--"
		var y := FIRST_ROW - i * ROW_STEP
		_write(surface, str(i + 1), -WIDTH / 2.0 + 0.1, y, unit, colour)
		_write(surface, rider, -WIDTH / 2.0 + NAME_AT, y, minf(unit, NAME_WIDTH / _units(rider)), colour)
		_write(surface, time, WIDTH / 2.0 - _units(time) * unit, y, unit, colour)
	_screen.mesh = surface.commit()


func _add_layer(glows: bool) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.8
	if glows:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var layer := MeshInstance3D.new()
	layer.material_override = material
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layer.visibility_range_end = SEEN_FROM
	add_child(layer)
	return layer


func _start() -> SurfaceTool:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.BACK)
	return surface


func _units(text: String) -> float:
	var wide := -0.75
	for letter in text:
		wide += (0.84 if letter == ":" else Letters.width(letter)) + 0.75
	return maxf(wide, 1.0)


func _write(surface: SurfaceTool, text: String, left: float, bottom: float, unit: float, colour: Color) -> void:
	surface.set_color(colour)
	for letter in text:
		if letter == ":":
			for y: float in [1.5, 3.5]:
				_stroke(surface, Vector2(0.42, y), Vector2(0.42, y), left, bottom, unit)
			left += (0.84 + 0.75) * unit
			continue
		for stroke: PackedVector2Array in Letters.strokes(letter):
			_stroke(surface, stroke[0], stroke[1], left, bottom, unit)
		left += (Letters.width(letter) + 0.75) * unit


func _stroke(surface: SurfaceTool, a: Vector2, b: Vector2, left: float, bottom: float, unit: float) -> void:
	var along := (b - a).normalized() * 0.42 if a != b else Vector2(0.42, 0.0)
	var side := along.orthogonal()
	var corners: Array[Vector2] = [a - along - side, a - along + side, b + along + side, b + along - side]
	# Clockwise when seen from the front.
	if (corners[1] - corners[0]).cross(corners[2] - corners[0]) > 0.0:
		corners.reverse()
	for i: int in [0, 1, 2, 0, 2, 3]:
		surface.add_vertex(Vector3(left + corners[i].x * unit, bottom + corners[i].y * unit, FRONT))
