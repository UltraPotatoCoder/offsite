@tool
extends RefCounted
## Finds the parts. Every script in parts/ holds static functions, and each one whose name does
## not start with "_" is a part that can be picked in the editor.

const FOLDER := "res://modules/places/kit/parts/"
const Shapes := preload("res://modules/places/kit/shapes.gd")

static var _scripts: Dictionary[String, GDScript] = {}
static var _materials: Dictionary[String, Material] = {}


static func names() -> PackedStringArray:
	_find()
	var found := PackedStringArray(_scripts.keys())
	found.sort()
	return found


static func draw(part: String, kit: Shapes) -> bool:
	_find()
	if not _scripts.has(part):
		push_error("There is no building part called '%s'." % part)
		return false
	_scripts[part].call(part, kit)
	kit.details(false)
	return true


## The materials of the other structures, so nothing new has to be loaded.
static func materials() -> Dictionary[String, Material]:
	if _materials.is_empty():
		for look: String in ["concrete", "metal", "wood", "stone"]:
			_materials[look] = load("res://modules/art/structures/%s.tres" % look)
		_materials["leaves"] = load("res://modules/art/structures/ivy.tres")
	return _materials


static func _find() -> void:
	if not _scripts.is_empty():
		return
	for file in ResourceLoader.list_directory(FOLDER):
		if file.get_extension() != "gd":
			continue
		var script: GDScript = load(FOLDER + file)
		for method in script.get_script_method_list():
			var name: String = method["name"]
			if not name.begins_with("_"):
				_scripts[name] = script
