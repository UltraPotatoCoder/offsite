extends Node
## Puts the modules together: the menu, and the level while a session is running.
## This is the only place that decides which level is loaded.

const LEVEL := preload("res://game/test_room.tscn")

var _level: Node


func _ready() -> void:
	Events.session_starting.connect(_on_session_starting)
	Events.session_ended.connect(_on_session_ended)
	# F5 in the editor goes straight into the game. Exported builds start on the menu.
	if OS.has_feature("editor"):
		Events.quick_play_requested.emit()


func _on_session_starting() -> void:
	_level = LEVEL.instantiate()
	add_child(_level)


func _on_session_ended(_reason: String) -> void:
	if _level != null:
		# Removed at once, so a new session can reuse the same node path.
		remove_child(_level)
		_level.queue_free()
		_level = null
