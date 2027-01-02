class_name VideoMenu
extends CanvasLayer
## The video settings screen: a preset on top, then a list for each setting. Everything
## works straight away, so you can see what it does and what it does to the frame rate.

signal closed

const CUSTOM := "Custom"

## Whose settings these are. Set this before the menu is added.
var graphics: Graphics

var _lists: Dictionary[StringName, OptionButton] = {}
var _preset := OptionButton.new()
var _view := HSlider.new()
var _view_text: Label

@onready var _rows: GridContainer = %Rows
@onready var _facts: Label = %Facts
@onready var _hint: Label = %Hint


func _ready() -> void:
	%BackButton.pressed.connect(close)
	for label in VideoOptions.PRESETS:
		_preset.add_item(label)
	_preset.add_item(CUSTOM)
	_preset.set_item_disabled(VideoOptions.PRESETS.size(), true)
	_preset.item_selected.connect(graphics.use_preset)
	_add_row("Preset", _preset, "Sets everything from Resolution down. You can change single settings after it.")
	_view.min_value = VideoOptions.NARROWEST
	_view.max_value = VideoOptions.WIDEST
	_view.step = 1.0
	_view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_view.value_changed.connect(graphics.set_view)
	for option in VideoOptions.LIST:
		if option == &"scale":
			_view_text = _add_row("", _view, "How much you see to each side. It gets wider with speed.")
		var list := OptionButton.new()
		for choice: String in VideoOptions.LIST[option]["choices"]:
			list.add_item(choice)
		list.item_selected.connect(func(value: int) -> void: graphics.set_value(option, value))
		_lists[option] = list
		_add_row(VideoOptions.LIST[option]["label"], list, VideoOptions.LIST[option]["hint"])
	graphics.changed.connect(_show_values)
	_show_values()
	hide()


func _process(_delta: float) -> void:
	if visible:
		_facts.text = "%d frames per second" % Engine.get_frames_per_second()


## Before the menus below this one, so that Esc only closes this.
func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	show()
	_preset.grab_focus()


func close() -> void:
	hide()
	closed.emit()


func _add_row(text: String, control: Control, hint: String) -> Label:
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	control.custom_minimum_size.x = 260.0
	for part: Control in [label, control]:
		part.add_theme_font_size_override("font_size", 18)
		part.mouse_entered.connect(func() -> void: _hint.text = hint)
		_rows.add_child(part)
	control.focus_entered.connect(func() -> void: _hint.text = hint)
	return label


func _show_values() -> void:
	var preset := graphics.current_preset()
	_preset.select(preset if preset >= 0 else VideoOptions.PRESETS.size())
	_view.set_value_no_signal(graphics.view)
	_view_text.text = "Field of view: %d°" % roundi(graphics.view)
	for option in _lists:
		_lists[option].select(graphics.values[option])
	# FSR smooths edges itself.
	_lists[&"smoothing"].disabled = Graphics.SCALES[graphics.values[&"scale"]] < 1.0
