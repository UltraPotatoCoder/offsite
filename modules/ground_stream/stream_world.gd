class_name StreamWorld
extends World
## Today's World on ground that is only loaded around the camera, for a map of 32.8 x 32.8 km.
## It answers the same questions, so the level, the bike and the player use it as it is.
##
## The map is still the one of 16 x 16 km, laid out again and again. With files_from 4, 4 it is
## in the middle, exactly where it is in the game.

const MAP := 16384.0
const ACROSS := 16

@export var files_from := Vector2i(4, 4)
## Keeps the scene close to this PC's own camera. Off, everything stays where it is.
@export var moves_back := false
## Off for a world without grass, rivers, bridges and tracks.
@export var has_details := true

var ground := GroundStream.new()
var plants := Foliage.new()

var _water: Array[Node3D] = []
var _grass: Node3D
## What has its place in the world, and moves with it.
var _stays: Array[Node3D] = []


func _enter_tree() -> void:
	pass


func _ready() -> void:
	ground.assets = preload("res://modules/art/ground/ground.tres")
	ground.material = preload("res://modules/art/ground/ground_material.tres")
	ground.world_squares = ACROSS
	ground.origin = Vector2i.ONE * ACROSS / 2
	ground.files_from = files_from
	ground.moves_back = moves_back
	WorldOrigin.offset = Vector3.ZERO
	ground.moved_back.connect(_on_moved_back)
	terrain = ground.terrain
	ground.square_shown.connect(func(square: Vector2i) -> void:
		plants.show_square(square, ground.file_square(square), ground.corner_of(square)))
	ground.square_dropped.connect(plants.drop_square)
	add_child(plants)
	add_child(ground)
	if has_details:
		_add_details()
	elif _water.is_empty():
		_add_water(Vector3.ZERO)


func _process(_delta: float) -> void:
	pass


func ground_height(place: Vector3) -> float:
	var height := ground.height_anywhere(place)
	return -34.0 if is_nan(height) else height


func water_height(place: Vector3) -> float:
	return _water[0].height_at(on_map(place))


func keep_grass_out(floors: Array[Dictionary]) -> void:
	if _grass != null:
		_grass.keep_out(floors)


func set_solid_around(body: Node3D) -> void:
	ground.solid_around = body


func is_settled() -> bool:
	return ground.is_settled() and plants.is_settled()


func _on_moved_back(by: Vector3) -> void:
	WorldOrigin.offset -= by
	plants.move_by(by)
	for thing in _stays:
		thing.position += by
	_water[0]._sea.position += by
	if _grass != null:
		_grass.grow_again()
	Events.world_moved.emit(by)


## Where a place is on the game's own map.
func on_map(place: Vector3) -> Vector3:
	var middle := _first_middle()
	place = WorldOrigin.to_world(place)
	return Vector3(fposmod(place.x - middle.x + MAP / 2.0, MAP) - MAP / 2.0, place.y,
			fposmod(place.z - middle.z + MAP / 2.0, MAP) - MAP / 2.0)


func _first_middle() -> Vector3:
	return Vector3((4 - files_from.x) * GroundStream.SQUARE, 0.0, (4 - files_from.y) * GroundStream.SQUARE)


func _add_details() -> void:
	for x in range(-2, 3):
		for z in range(-2, 3):
			var middle := _first_middle() + Vector3(x, 0.0, z) * MAP
			if maxf(absf(middle.x), absf(middle.z)) < MAP * 1.5:
				_add_water(middle)
				var bridges: Node3D = preload("res://modules/world/bridges.tscn").instantiate()
				bridges.position = middle
				add_child(bridges)
				_stays.append(bridges)
	_grass = Node3D.new()
	_grass.set_script(preload("res://modules/world/grass/grass.gd"))
	_grass.terrain = terrain
	if not ground.card_maps().is_empty():
		_grass.card_maps = ground.card_maps
	add_child(_grass)
	ground.square_shown.connect(func(square: Vector2i) -> void:
		var camera := get_viewport().get_camera_3d()
		if camera != null and (square - ground.world_square(camera.global_position)).length() < 2.0:
			_grass.grow_again())
	var trails: Node3D = preload("res://modules/world/trails/trails.tscn").instantiate()
	trails.world = self
	trails.grass = _grass
	# It reaches 9 km in the game, and beyond that no mark or dust would be drawn.
	for part: String in ["Marks", "Dust"]:
		trails.get_node(part).multimesh.custom_aabb = AABB(Vector3(-17000, -200, -17000), Vector3(34000, 2000, 34000))
	add_child(trails)


## The rivers of one copy of the map. Only the first one draws the sea.
func _add_water(middle: Vector3) -> void:
	var water := Node3D.new()
	water.set_script(preload("res://modules/world/water.gd"))
	water.paths = preload("res://modules/world/data/paths.res")
	water.position = middle
	add_child(water)
	water._sea.top_level = true
	water._sea.visible = _water.is_empty()
	_water.append(water)
	_stays.append(water)
