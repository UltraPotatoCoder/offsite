extends CanvasLayer
## Shows short messages for the player on this PC, on top of everything else. Any module can
## send one:
##
##   Events.player_told.emit("No room for more")

const SECONDS := 3.0

var _left := 0.0

@onready var _text: Label = $Text


func _ready() -> void:
	_text.hide()
	Events.player_told.connect(_on_player_told)
	Events.session_ended.connect(func(_reason: String) -> void: _text.hide())


func _process(delta: float) -> void:
	if _text.visible:
		# The frame in which the map loads is very long, and nobody sees anything then.
		_left -= minf(delta, 0.1)
		_text.visible = _left > 0.0


func _on_player_told(text: String) -> void:
	_text.text = text
	_left = SECONDS
	_text.show()
