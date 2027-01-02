extends SceneTree
## Bakes every building in blueprints/, and its other colours. Run it after changing a part:
##
##   godot --headless --path . --script res://modules/places/kit/bake.gd
##
## Add names after -- to bake only those, such as "-- small_station".

const BLUEPRINTS := "res://modules/places/kit/blueprints/"
## The same building in other colours: the new model, its blueprint and its palette.
const RECOLOURED: Array[Array] = [
	["small_station_mint", "small_station", "mint"],
]


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	var only := OS.get_cmdline_user_args()
	for file in ResourceLoader.list_directory(BLUEPRINTS):
		var building := file.get_basename()
		if only.is_empty() or building in only:
			_bake_one(building, building, null)
	for other in RECOLOURED:
		if only.is_empty() or other[0] in only:
			_bake_one(other[0], other[1], load("res://modules/places/kit/palettes/%s.tres" % other[2]))
	quit()


func _bake_one(model: String, blueprint: String, colours: BuildingPalette) -> void:
	var building: BuildingBlueprint = load(BLUEPRINTS + blueprint + ".tscn").instantiate()
	root.add_child(building)
	print(building.bake(model, colours))
	building.free()
