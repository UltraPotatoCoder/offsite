class_name BagData
extends Resource
## One kind of bag, such as a backpack or a side bag. To add a bigger one, make a new file
## in modules/inventory/bags, named after its id, and give it to Inventories.change_bag.

## The same as the file name, and never changed later.
@export var id: StringName
@export var display_name: String
@export_range(1, 60) var slots: int = 8
