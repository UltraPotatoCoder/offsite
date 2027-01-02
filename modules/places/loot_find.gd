class_name LootFind
extends Resource
## One item in a LootList.

## The id of the item, from modules/core/items/data.
@export var item: StringName
## How often it turns up, next to the others in the list. 2 is twice as often as 1.
@export_range(0.0, 20.0, 0.1, "or_greater") var chance := 1.0
## How many you find at once: from 1 up to this.
@export_range(1, 99) var most := 1
