extends PanelContainer
## Shows the buttons and sliders that modules registered with TestMenu, grouped by module,
## with the frame rate and your place on the map on top.

const COLUMNS := 2

## Each slider with the entry it belongs to and its text.
var _sliders: Array[Dictionary] = []

@onready var _rows: VBoxContainer = %Rows
@onready var _scroll: ScrollContainer = %Scroll
@onready var _facts: Label = %Facts


func _ready() -> void:
	TestMenu.changed.connect(_rebuild)
	_rebuild()


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var place := camera.global_position
		_facts.text = "%d frames per second\nx %d, z %d, height %d m" % [Engine.get_frames_per_second(), place.x, place.z, place.y]
	# As tall as the list, or as the screen when the list is longer.
	_scroll.custom_minimum_size.y = minf(_rows.get_combined_minimum_size().y, get_viewport_rect().size.y - 150.0)
	# Sliders follow the real value while the menu is open, without setting it again.
	for row in _sliders:
		var value: float = row["entry"]["value"].call()
		row["slider"].set_value_no_signal(value)
		row["label"].text = "%s: %.1f" % [row["entry"]["label"], value]


func _rebuild() -> void:
	_sliders.clear()
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()

	var groups: Array[String] = []
	for button in TestMenu.buttons:
		if button["group"] not in groups:
			groups.append(button["group"])
	for group in groups:
		var heading := Label.new()
		heading.text = group
		_rows.add_child(heading)
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		_rows.add_child(grid)
		for entry in TestMenu.buttons:
			if entry["group"] != group:
				continue
			if entry.has("value"):
				_add_slider(entry)
			else:
				var button := Button.new()
				button.text = entry["label"]
				button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				button.add_theme_font_size_override("font_size", 15)
				button.pressed.connect(entry["action"])
				grid.add_child(button)


func _add_slider(entry: Dictionary) -> void:
	var label := Label.new()
	var slider := HSlider.new()
	slider.min_value = entry["from"]
	slider.max_value = entry["to"]
	slider.step = 0.0
	slider.custom_minimum_size.y = 28.0
	slider.value_changed.connect(entry["action"])
	_rows.add_child(label)
	_rows.add_child(slider)
	_sliders.append({ "entry": entry, "label": label, "slider": slider })
