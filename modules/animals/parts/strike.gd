class_name Strike
extends Node
## Hitting something close by, such as a bite or a punch: a short wind-up, the hit, and a pause.

## The moment of the hit. Whoever listens checks if the target is still within [member reach].
signal landed

@export var damage := 10.0
@export var reach := 1.8 ## In metres.
@export var wind_up := 0.25 ## Seconds before it lands, so that there is time to dodge.
@export var pause := 1.2 ## Seconds after it landed until the next one.

var _landing := false
var _left := 0.0


func is_ready() -> bool:
	return _left <= 0.0


## True from the start of the wind-up until it lands.
func is_winding_up() -> bool:
	return _landing


func start() -> void:
	if is_ready():
		_landing = true
		_left = wind_up


func cancel() -> void:
	_landing = false


func _physics_process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	if _left <= 0.0 and _landing:
		_landing = false
		_left = pause
		landed.emit()
