class_name Bag
extends RefCounted
## A bag with items in it. Each slot holds one kind of item, up to its max_stack.
## Only the host changes bags. The other PCs get a copy from Inventories.

const FOLDER := "res://modules/inventory/bags/"

var data: BagData
## What is in each slot, empty for nothing, and how many.
var items: Array[StringName] = []
var counts: Array[int] = []


func _init(kind: BagData) -> void:
	data = kind
	items.resize(kind.slots)
	counts.resize(kind.slots)


func has_slot(slot: int) -> bool:
	return slot >= 0 and slot < items.size()


func is_free(slot: int) -> bool:
	return counts[slot] == 0


func is_empty() -> bool:
	return counts.all(func(count: int) -> bool: return count == 0)


func count_of(item: StringName) -> int:
	var total := 0
	for slot in items.size():
		total += counts[slot] if items[slot] == item else 0
	return total


## Puts as many as fit into one slot. Returns how many went in.
func put(slot: int, item: StringName, count: int) -> int:
	if not is_free(slot) and items[slot] != item:
		return 0
	var moved := clampi(Items.get_item(item).max_stack - counts[slot], 0, count)
	if moved > 0:
		items[slot] = item
		counts[slot] += moved
	return moved


func take(slot: int, count: int) -> void:
	counts[slot] = maxi(counts[slot] - count, 0)
	if counts[slot] == 0:
		items[slot] = &""


## Fills slots that already have some of this item, or else free slots. Returns how many
## did not fit.
func add(item: StringName, count: int, only_to_same: bool) -> int:
	for slot in items.size():
		if count > 0 and is_free(slot) != only_to_same:
			count -= put(slot, item, count)
	return count


## As plain values, for sending to another PC or for a save file.
func to_values() -> Array:
	return [String(data.id), items.duplicate(), counts.duplicate()]


## Leaves out items that the game no longer has, which can be in an old save.
static func from_values(values: Array) -> Bag:
	var bag := Bag.new(load(FOLDER + values[0] + ".tres") as BagData)
	for slot in mini(bag.items.size(), (values[1] as Array).size()):
		if Items.has_item(values[1][slot]):
			bag.items[slot] = values[1][slot]
			bag.counts[slot] = values[2][slot]
	return bag
