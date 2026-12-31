extends Node3D
## Runs a whole day in one minute over a few blocks. Drag the slider to stop at a time.

const DAY_SECONDS := 60.0

var _running := true

@onready var _climate: Climate = $Climate
@onready var _slider: HSlider = $Screen/Hour


func _ready() -> void:
	_slider.drag_started.connect(func() -> void: _running = false)
	_slider.value_changed.connect(func(value: float) -> void: _climate.hour = value)


func _process(delta: float) -> void:
	if _running:
		_climate.hour = fposmod(_climate.hour + delta * 24.0 / DAY_SECONDS, 24.0)
	_slider.set_value_no_signal(_climate.hour)
