class_name Waterside
extends Node3D
## Lets the player drink with E and fill bottles with F, in a river or right beside it.
## The player turns it on while on foot, only on their own PC.

signal drank
signal filled_bottles

const LOOK_EVERY := 0.2
## How far in front of the player the water can be, and how far below their feet.
const AHEAD := 0.9
const BELOW := 0.9

var active := false:
	set(value):
		active = value
		set_physics_process(value)
		if not value:
			_show_at(Vector3.INF)

var _look_in := 0.0

@onready var _drink: Interactable = $Drink
@onready var _fill: Interactable = $Fill


func _ready() -> void:
	_drink.used.connect(func(_peer_id: int) -> void: drank.emit())
	_fill.used.connect(func(_peer_id: int) -> void: filled_bottles.emit())
	active = false


func _physics_process(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_show_at(_find_water())


## The surface of the nearest fresh water within reach, or INF.
func _find_water() -> Vector3:
	var player: Node3D = get_parent()
	var feet := player.global_position
	if not CapsulePlayer.water_height.is_valid():
		return Vector3.INF
	for ahead: float in [0.0, AHEAD]:
		var place := feet - player.global_basis.z * ahead
		var hit := get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(place + Vector3.UP * 0.9, place + Vector3.DOWN * 1.5, 1))
		var bottom: float = hit["position"].y if not hit.is_empty() else feet.y - 1.5
		place.y = CapsulePlayer.water_height.call(place)
		# The sea is salt water.
		if place.y > bottom + 0.05 and place.y > feet.y - BELOW and place.y > CapsulePlayer.sea_level + 0.05:
			return place
	return Vector3.INF


func _show_at(place: Vector3) -> void:
	_drink.enabled = place.is_finite()
	_fill.enabled = place.is_finite()
	if place.is_finite():
		global_position = place
