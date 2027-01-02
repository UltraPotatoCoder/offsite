extends Node
## Puts the modules together: the menu, and the level while a session is running.
## This is the only place that decides which level is loaded.

const LEVEL := preload("res://game/level.tscn")
## The name of the save. There is one world for now.
const SAVE := "world"

var _level: Node


## Before the menu is ready, because that shows whether there is a world to continue. The
## checks in tests use this scene too, and they must not touch the real save.
func _enter_tree() -> void:
	if get_tree().current_scene == self:
		SaveGame.slot = SAVE


func _ready() -> void:
	Events.session_starting.connect(_on_session_starting)
	Events.session_ended.connect(_on_session_ended)
	# F5 in the editor goes straight into the game. Exported builds start on the menu,
	# unless they are started with: OffSite.exe -- --play
	if OS.has_feature("editor") or "--play" in OS.get_cmdline_user_args():
		# Lets the "Loading" text show first, because loading the map stops the picture.
		await get_tree().process_frame
		await get_tree().process_frame
		Events.quick_play_requested.emit()


func _on_session_starting() -> void:
	_level = LEVEL.instantiate()
	add_child(_level)


func _on_session_ended(_reason: String) -> void:
	if _level != null:
		_level.save_game()
		# Removed at once, so a new session can reuse the same node path.
		remove_child(_level)
		_level.queue_free()
		_level = null
