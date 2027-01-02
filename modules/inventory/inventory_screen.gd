class_name InventoryScreen
extends CanvasLayer
## Shows your backpack, and next to it the bags of a bike or what you search. It only
## shows what Inventories knows and asks it for changes.

const COLUMNS := 4
const MESSAGE_SECONDS := 2.5

var _inventories: Inventories
## The bags next to the backpack, or empty.
var _other := ""
var _slots: Array[InventorySlot] = []
var _message_left := 0.0

@onready var _window: Control = $Window
@onready var _mine: VBoxContainer = %Mine
@onready var _theirs: VBoxContainer = %Theirs
@onready var _message: Label = $Message


func setup(inventories: Inventories) -> void:
	_inventories = inventories
	_inventories.changed.connect(_on_changed)
	_inventories.told.connect(_show_message)


func _ready() -> void:
	_window.hide()
	_message.hide()
	%TakeAll.pressed.connect(func() -> void: _inventories.take_all(_other))
	%FillTank.pressed.connect(func() -> void: _inventories.fill_tank(_other))
	# Letting go outside the bags drops it on the ground.
	$Window/Background.set_drag_forwarding(Callable(),
			func(_at: Vector2, what: Variant) -> bool: return what is Dictionary and what.has("holder"),
			func(_at: Vector2, what: Variant) -> void:
				_inventories.drop(what["holder"], what["at"], what["item"], what["count"]))


## Before everything else, because Tab and Esc also mean something to the other menus.
func _input(event: InputEvent) -> void:
	if not _window.visible:
		if event.is_action_pressed("inventory") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			open("")
			get_viewport().set_input_as_handled()
	elif ["inventory", "bike_bags", "interact", "pause"].any(func(action: String) -> bool: return event.is_action_pressed(action)):
		close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("test_menu"):
		# The test menu takes over the mouse.
		close()


func _process(delta: float) -> void:
	if _message.visible:
		_message_left -= delta
		_message.visible = _message_left > 0.0
	if _window.visible and not _other.is_empty() and not _inventories.can_reach(multiplayer.get_unique_id(), _other):
		close()


func open(other: String) -> void:
	_other = other
	_build()
	_window.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	_window.hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_changed(holder: String) -> void:
	if not _window.visible or (holder != _other and holder != _inventories.my_holder()):
		return
	# Another bag can have more slots.
	if _slots.size() == _count_slots(_inventories.my_holder()) + _count_slots(_other):
		_refresh()
	else:
		_build()


func _count_slots(holder: String) -> int:
	var total := 0
	for bag in _inventories.bags_of(holder):
		total += bag.items.size()
	return total


func _build() -> void:
	_slots.clear()
	_add_bags(_mine, _inventories.my_holder())
	_add_bags(_theirs, _other)
	%TheirPanel.visible = not _other.is_empty()
	%TakeAll.visible = _inventories.is_take_only(_other)
	%FillTank.visible = _inventories.has_tank(_other)
	_refresh()


func _add_bags(column: VBoxContainer, holder: String) -> void:
	for old in column.get_children():
		column.remove_child(old)
		old.queue_free()
	var bags := _inventories.bags_of(holder)
	for i in bags.size():
		var heading := Label.new()
		heading.text = bags[i].data.display_name
		column.add_child(heading)
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		column.add_child(grid)
		for k in bags[i].items.size():
			var slot := InventorySlot.new()
			slot.holder = holder
			slot.at = Vector2i(i, k)
			slot.received.connect(_on_received)
			slot.sent.connect(_on_sent)
			slot.split.connect(_on_split)
			grid.add_child(slot)
			_slots.append(slot)


func _refresh() -> void:
	for slot in _slots:
		var bag := _inventories.bags_of(slot.holder)[slot.at.x]
		slot.show_item(bag.items[slot.at.y], bag.counts[slot.at.y])


func _on_received(slot: InventorySlot, what: Dictionary) -> void:
	_inventories.move(what["holder"], what["at"], what["item"], what["count"], slot.holder, slot.at)


func _on_sent(slot: InventorySlot) -> void:
	if not _other.is_empty():
		var to := _other if slot.holder != _other else _inventories.my_holder()
		_inventories.send(slot.holder, slot.at, slot.item, to)


## Puts half of it in the first free slot of the same backpack or bike.
func _on_split(slot: InventorySlot) -> void:
	for free in _slots:
		if slot.count > 1 and free.holder == slot.holder and free.count == 0:
			_inventories.move(slot.holder, slot.at, slot.item, slot.count / 2, free.holder, free.at)
			return


func _show_message(text: String) -> void:
	_message.text = text
	_message_left = MESSAGE_SECONDS
	_message.show()
