class_name NameScreen
extends CanvasLayer
## Asks the player what they want to be called on the scoreboards. Enter keeps it, and Esc
## leaves it as it was.

signal chosen(text: String)

@onready var _name: LineEdit = $Window/Lines/Name


func _ready() -> void:
	hide()
	_name.max_length = TimeBoard.NAME_LETTERS
	_name.text_submitted.connect(func(text: String) -> void:
		close()
		chosen.emit(text))


## Before everything else, because Esc also opens the menu.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("test_menu"):
		# The test menu takes over the mouse.
		close()


func open(now: String) -> void:
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_name.text = now
	_name.grab_focus()
	_name.select_all()


func close() -> void:
	hide()
	_name.release_focus()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
