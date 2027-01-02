class_name BikeDash
extends CanvasLayer
## Speed and fuel on the screen of whoever rides the bike. The bike shows and hides it.

## With less than this part of the tank left, the fuel turns to a warning colour.
const LOW_FUEL := 0.2

@onready var _gauge: DashGauge = $Gauge
@onready var _speed: Label = $Gauge/Speed
@onready var _fuel: Label = $Gauge/Fuel


## [param speed] is in m/s, and [param fuel] goes from 0 to 1, a full tank.
func show_ride(speed: float, fuel: float) -> void:
	var kmh := absf(speed) * 3.6
	_speed.text = str(roundi(kmh))
	_fuel.text = "FUEL" if fuel > 0.0 else "EMPTY"
	_fuel.modulate = DashGauge.fuel_colour(fuel)
	_gauge.kmh = kmh
	_gauge.fuel = fuel
	_gauge.queue_redraw()
