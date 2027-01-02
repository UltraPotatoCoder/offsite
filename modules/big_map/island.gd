class_name Island
extends Node3D
## The island: ground, plants, water, bridges and towns, loaded around the camera. It answers the
## same questions as World, so that it can take its place later. Needs the files that
## build/build_map.gd makes.

const DATA := "res://modules/big_map/data/"
const SQUARES := 16

var ground := GroundStream.new()
var plants := Foliage.new()
var towns: TownStream

var _water := Node3D.new()


static func is_built() -> bool:
	return ResourceLoader.exists(DATA + "paths.res")


func _ready() -> void:
	ground.folder = DATA + "terrain"
	ground.assets = preload("res://modules/art/ground/ground.tres")
	ground.material = preload("res://modules/art/ground/ground_material.tres")
	ground.world_squares = SQUARES
	ground.files_across = SQUARES
	ground.origin = Vector2i.ONE * SQUARES / 2
	ground.moves_back = false
	plants.folder = DATA + "plants"
	ground.square_shown.connect(func(square: Vector2i) -> void:
		plants.show_square(square, ground.file_square(square), ground.corner_of(square)))
	ground.square_dropped.connect(plants.drop_square)
	_water.set_script(preload("res://modules/world/water.gd"))
	_water.paths = load(DATA + "paths.res")
	add_child(plants)
	add_child(ground)
	add_child(_water)
	if ResourceLoader.exists(DATA + "towns.res"):
		towns = TownStream.new(load(DATA + "towns.res"))
		add_child(towns)
	if ResourceLoader.exists(DATA + "bridges.scn"):
		add_child((load(DATA + "bridges.scn") as PackedScene).instantiate())
	else:
		push_warning("The island has no bridges yet: run modules/big_map/build/build_bridges.gd")


## The ground, or the bottom of the water. Open sea has none, so there it is the sea bed.
func ground_height(place: Vector3) -> float:
	var height := ground.height_anywhere(place)
	return -34.0 if is_nan(height) else height


func water_height(place: Vector3) -> float:
	return _water.height_at(place)


## The number of the ground texture with the most of it there, or -1 above the ground.
func ground_kind(place: Vector3) -> int:
	var found := ground.terrain.data.get_texture_id(place)
	if is_nan(found.x) or place.y > ground_height(place) + 0.3:
		return -1
	return int(found.y if found.z > 0.5 else found.x)


## The body whose surroundings get solid ground. Until this is called it is the camera.
func set_solid_around(body: Node3D) -> void:
	ground.solid_around = body


func is_settled() -> bool:
	return ground.is_settled() and plants.is_settled() and (towns == null or towns.is_settled())
