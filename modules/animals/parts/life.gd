class_name Life
extends Node
## Health that can be lost. Only the host should call [method hurt].

signal was_hurt(amount: float, by: SenseTarget)
signal died(by: SenseTarget)

@export var most := 100.0

@onready var health := most


func is_dead() -> bool:
	return health <= 0.0


## [param by] is who did it, or null.
func hurt(amount: float, by: SenseTarget = null) -> void:
	if is_dead() or amount <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	was_hurt.emit(amount, by)
	if is_dead():
		died.emit(by)
