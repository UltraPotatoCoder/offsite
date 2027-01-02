@tool
class_name BuildingPart
extends Node3D
## One part of a building, such as a wall with a window. You see it in the editor only: the
## game uses the baked model of the whole building.

const Library := preload("res://modules/places/kit/library.gd")
const Shapes := preload("res://modules/places/kit/shapes.gd")

## Which part. Every function in parts/ is one.
@export var part := "wall":
	set(value):
		part = value
		_redraw()
## Width, height and depth in metres. 0 means the usual size.
@export var size := Vector3.ZERO:
	set(value):
		size = value
		_redraw()
## Some parts come in kinds, such as a window that is whole, broken, boarded up or empty. The README lists them.
@export_range(0, 9) var variant := 0:
	set(value):
		variant = value
		_redraw()
## What a sign says.
@export var text := "":
	set(value):
		text = value
		_redraw()
## A colour for this part alone. Fully see-through means the colour of the palette.
@export var colour := Color.TRANSPARENT:
	set(value):
		colour = value
		_redraw()

var _picture: MeshInstance3D
var _is_waiting := false


func _ready() -> void:
	_redraw()


func _validate_property(property: Dictionary) -> void:
	if property["name"] == "part":
		property["hint"] = PROPERTY_HINT_ENUM
		property["hint_string"] = ",".join(Library.names())


## The building this part belongs to, or null.
func blueprint() -> BuildingBlueprint:
	var above := get_parent()
	while above and not above is BuildingBlueprint:
		above = above.get_parent()
	return above as BuildingBlueprint


func _redraw() -> void:
	if Engine.is_editor_hint() and is_inside_tree() and not _is_waiting:
		_is_waiting = true
		_draw_picture.call_deferred()


func _draw_picture() -> void:
	_is_waiting = false
	var building := blueprint()
	var kit := Shapes.new()
	kit.start(self, Transform3D.IDENTITY, building.palette if building and building.palette else BuildingPalette.new(), hash(String(name)))
	Library.draw(part, kit)
	if not _picture:
		_picture = MeshInstance3D.new()
		add_child(_picture, false, Node.INTERNAL_MODE_BACK)
	# Both meshes in one, because this is only to look at.
	var mesh := kit.build(Library.materials())
	var small := kit.build_details(Library.materials())
	for i in small.get_surface_count():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, small.surface_get_arrays(i))
		mesh.surface_set_material(mesh.get_surface_count() - 1, small.surface_get_material(i))
	_picture.mesh = mesh


## Draws the part again with the colours the building has now.
func refresh() -> void:
	_redraw()
