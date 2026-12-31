extends CanvasLayer
## Shows the health of the player on this PC. Hidden while no one is playing.

@onready var _bar: ProgressBar = $Bar


func _ready() -> void:
	hide()
	Events.health_changed.connect(_on_health_changed)
	Events.session_ended.connect(func(_reason: String) -> void: hide())


func _on_health_changed(health: float, max_health: float) -> void:
	_bar.max_value = max_health
	_bar.value = health
	show()
