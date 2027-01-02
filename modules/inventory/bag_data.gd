class_name BagData
extends Resource
## One kind of bag, such as a backpack, a side bag or a shelf with loot. To add a bigger one, make a new file
## in modules/inventory/bags, named after its id, and give it to Inventories.change_bag.

## The same as the file name, and never changed later.
@export var id: StringName
@export var display_name: String
@export_range(1, 60) var slots: int = 8
## For loot: things can come out of it, but not go in, because it is filled again later.
@export var take_only := false
