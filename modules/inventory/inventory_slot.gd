class_name InventorySlot
extends Panel
## One slot on the inventory screen. Drag it to another slot to move what is in it.

## Something was dragged here. [param what] is what [method carried] returned there.
signal received(slot: InventorySlot, what: Dictionary)
signal sent(slot: InventorySlot)
signal split(slot: InventorySlot)
signal used(slot: InventorySlot)

const SIDE := 92.0
## A colour for each ItemData.Category, until items have pictures.
const COLOURS: Array[Color] = [
	Color("7d8288"), Color("b0793a"), Color("3f7cac"), Color("b0413a"), Color("8a7448"),
	Color("5b5f66"), Color("a89a3c"), Color("73543f"), Color("5f8a4c"),
]

var holder := ""
## Which bag, and which slot in it.
var at := Vector2i.ZERO
var item: StringName
var count := 0

var _style := StyleBoxFlat.new()
var _name := Label.new()
var _count := Label.new()


func _init() -> void:
	custom_minimum_size = Vector2(SIDE, SIDE)
	_style.set_corner_radius_all(4)
	_style.set_border_width_all(2)
	_style.border_color = Color("525c52")
	add_theme_stylebox_override("panel", _style)
	for label: Label in [_name, _count]:
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
	_name.add_theme_font_size_override("font_size", 15)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_count.add_theme_font_size_override("font_size", 20)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM


func show_item(id: StringName, how_many: int) -> void:
	item = id
	count = how_many
	if count == 0:
		_style.bg_color = Color(0.15, 0.17, 0.16)
		_name.text = ""
		_count.text = ""
		tooltip_text = ""
		return
	var data := Items.get_item(id)
	_style.bg_color = COLOURS[data.category].darkened(0.25)
	_name.text = data.display_name
	_count.text = str(count) if data.max_stack > 1 else ""
	tooltip_text = "%s\n%s\n%.1f kg" % [data.display_name, data.description, data.weight * count]
	if not data.use_text().is_empty():
		tooltip_text += "\nDouble click to " + data.use_text()


func carried() -> Dictionary:
	return { "holder": holder, "at": at, "item": item, "count": count }


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or count == 0:
		return
	if click.button_index == MOUSE_BUTTON_LEFT and click.shift_pressed:
		sent.emit(self)
		accept_event()
	elif click.button_index == MOUSE_BUTTON_LEFT and click.double_click:
		used.emit(self)
		accept_event()
	elif click.button_index == MOUSE_BUTTON_RIGHT:
		split.emit(self)
		accept_event()


func _get_drag_data(_at_position: Vector2) -> Variant:
	if count == 0:
		return null
	var preview := Label.new()
	preview.text = _name.text + (" x%d" % count if count > 1 else "")
	set_drag_preview(preview)
	return carried()


func _can_drop_data(_at_position: Vector2, what: Variant) -> bool:
	return what is Dictionary and what.has("holder")


func _drop_data(_at_position: Vector2, what: Variant) -> void:
	received.emit(self, what)
