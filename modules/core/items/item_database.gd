extends Node
## The shared item list. Loads every item file in the data folder at start.

const DATA_FOLDER := "res://modules/core/items/data/"

var _items: Dictionary[StringName, ItemData] = {}


func _ready() -> void:
	for file in ResourceLoader.list_directory(DATA_FOLDER):
		if file.ends_with(".tres"):
			_add(DATA_FOLDER + file)


func has_item(id: StringName) -> bool:
	return _items.has(id)


## Returns the item, or null with an error when no item has this id.
func get_item(id: StringName) -> ItemData:
	if not _items.has(id):
		push_error("Unknown item: %s" % id)
		return null
	return _items[id]


func all_items() -> Array[ItemData]:
	return _items.values()


func _add(path: String) -> void:
	var item := load(path) as ItemData
	if item == null or item.id.is_empty():
		push_error("Not a valid item file: %s" % path)
	elif _items.has(item.id):
		push_error("Two items use the id %s: %s" % [item.id, path])
	else:
		_items[item.id] = item
