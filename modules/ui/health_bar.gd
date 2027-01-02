extends CanvasLayer
## Shows the health, food and water of the player on this PC, and what is wrong with them.
## Hidden while no one is playing.

const LOW := 20.0
const WARNING := Color(0.93, 0.7, 0.42)
const DANGER := Color(0.95, 0.42, 0.32)

@onready var _health: ProgressBar = %Health
@onready var _food: ProgressBar = %Food
@onready var _water: ProgressBar = %Water
@onready var _status: Label = %Status


func _ready() -> void:
	hide()
	Events.health_changed.connect(_on_health_changed)
	Events.needs_changed.connect(_on_needs_changed)
	Events.session_ended.connect(func(_reason: String) -> void: hide())


func _on_health_changed(health: float, max_health: float) -> void:
	_health.max_value = max_health
	_health.value = health
	show()


func _on_needs_changed(food: float, water: float, is_sick: bool) -> void:
	_food.value = food
	_water.value = water
	var dangers := PackedStringArray()
	if is_sick:
		dangers.append("Sick from dirty water")
	if food <= 0.0:
		dangers.append("Starving")
	if water <= 0.0:
		dangers.append("Dying of thirst")
	var warnings := PackedStringArray()
	if food > 0.0 and food < LOW:
		warnings.append("Hungry")
	if water > 0.0 and water < LOW:
		warnings.append("Thirsty")
	_status.text = ", ".join(dangers if not dangers.is_empty() else warnings)
	_status.modulate = DANGER if not dangers.is_empty() else WARNING
