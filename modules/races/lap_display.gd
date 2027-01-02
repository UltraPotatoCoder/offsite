class_name LapDisplay
extends CanvasLayer
## The time of the lap you are riding, at the top of your screen, and below it how the last
## one went.

const RESULT_SECONDS := 7.0

var _result_for := 0.0

@onready var _lap: Control = $Box/Lap
@onready var _track: Label = $Box/Lap/Lines/Track
@onready var _time: Label = $Box/Lap/Lines/Time
@onready var _result: Label = $Box/Result


func _ready() -> void:
	_lap.hide()
	_result.hide()
	set_process(false)


func _process(delta: float) -> void:
	_result_for -= delta
	if _result_for <= 0.0:
		_result.hide()
		set_process(false)


func show_lap(track_name: String, seconds: float) -> void:
	_lap.show()
	_track.text = track_name.to_upper()
	_time.text = LapClock.as_text(seconds)


func hide_lap() -> void:
	_lap.hide()


func show_result(text: String) -> void:
	_result.text = text
	_result.show()
	_result_for = RESULT_SECONDS
	set_process(true)
