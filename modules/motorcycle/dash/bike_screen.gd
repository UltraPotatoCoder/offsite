class_name BikeScreen
extends Node3D
## The small screen on the bike itself, with the same speed and fuel. Everybody sees it.
## Its origin is the middle of the screen, which faces +Z.

@onready var _speed: Label3D = $Speed
@onready var _fuel: MeshInstance3D = $Fuel
@onready var _fuel_width: float = (_fuel.mesh as QuadMesh).size.x
@onready var _colour: StandardMaterial3D = _fuel.get_surface_override_material(0)


## [param speed] is in m/s, and [param fuel] goes from 0 to 1, a full tank.
func show_ride(speed: float, fuel: float) -> void:
	_speed.text = str(roundi(absf(speed) * 3.6))
	# It shrinks towards its left end.
	_fuel.scale.x = maxf(fuel, 0.01)
	_fuel.position.x = (_fuel.scale.x - 1.0) * _fuel_width / 2.0
	_colour.albedo_color = DashGauge.fuel_colour(fuel)
