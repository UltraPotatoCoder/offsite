class_name World
extends Node3D
## The map: ground, water, plants, roads and bridges. It loads and shows itself around
## the camera. Put world.tscn in a level and it works.

const HALF_SIZE := 8192.0
const SEA_LEVEL := 0.0

## Follows the camera, whichever one is in use. The terrain draws its finest detail here.
var _focus := Marker3D.new()

@onready var terrain: Terrain3D = $Terrain


func _enter_tree() -> void:
	# Before the terrain is ready, because it needs to know this from the start.
	if _focus.get_parent() == null:
		add_child(_focus, false, Node.INTERNAL_MODE_FRONT)
		$Terrain.clipmap_target = _focus
		$Terrain.collision_target = _focus


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		_focus.global_position = camera.global_position


## The ground, or the bottom of the water. Falls back to the sea bed outside the map.
func ground_height(place: Vector3) -> float:
	var height := terrain.data.get_height(place)
	return -34.0 if is_nan(height) else height


## The surface of the river or sea at a position. It is dry where the ground is higher.
func water_height(place: Vector3) -> float:
	return $Water.height_at(place)


## The kind of ground at a position: the number of the terrain texture with the most of it
## there, in the order of GROUNDS in trails.gd. 4 is sand and 7 is snow. It is -1 on a
## bridge, in the air and off the map.
func ground_kind(place: Vector3) -> int:
	var found := terrain.data.get_texture_id(place)
	if is_nan(found.x) or place.y > ground_height(place) + 0.3:
		return -1
	return int(found.y if found.z > 0.5 else found.x)


## Keeps grass away from floors. Each one is { "place": Transform3D, "size": Vector2 }, with
## the size along its x and z. Call it before the first frame, because grass that is already
## there stays. There is room for 16.
func keep_grass_out(floors: Array[Dictionary]) -> void:
	$Grass.keep_out(floors)


## The body whose surroundings get solid ground. Normally this PC's own player. Until
## this is called it is the camera.
func set_solid_around(body: Node3D) -> void:
	terrain.collision_target = body


## True once the ground, trees and rocks around the camera are all there.
func is_settled() -> bool:
	return $Scatter.is_settled()
