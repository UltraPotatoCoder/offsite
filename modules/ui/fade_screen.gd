class_name FadeScreen
extends CanvasLayer
## Goes dark for a moment, for sleeping and dying. A level puts it in and calls [method cover].

const FADE_SECONDS := 0.8

var _tween: Tween

@onready var _dark: Control = $Dark
@onready var _text: Label = $Dark/Text


func _ready() -> void:
	_dark.hide()


## True from the start until it is fully light again.
func is_covering() -> bool:
	return _dark.visible


## Goes dark after [param wait] seconds, shows [param text] for [param seconds], and gets light
## again. [param in_the_dark] is called once nothing can be seen.
func cover(text: String, seconds: float, in_the_dark: Callable, wait := 0.0) -> void:
	if _tween != null:
		_tween.kill()
	_text.text = text
	_dark.modulate.a = 0.0
	_dark.show()
	_tween = create_tween()
	_tween.tween_interval(wait)
	_tween.tween_property(_dark, "modulate:a", 1.0, FADE_SECONDS)
	_tween.tween_callback(in_the_dark)
	_tween.tween_interval(seconds)
	_tween.tween_property(_dark, "modulate:a", 0.0, FADE_SECONDS)
	_tween.tween_callback(_dark.hide)
