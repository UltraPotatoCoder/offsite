class_name ItemData
extends Resource
## One kind of item. To add an item, make a new file in modules/core/items/data.

enum Category { RESOURCE, FOOD, DRINK, HEAL, TOOL, WEAPON, AMMO, BIKE_PART, SHELTER }

## Unique, lowercase, and never changed later: save files refer to it.
@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var category: Category = Category.RESOURCE
## How many fit in one inventory slot.
@export_range(1, 999) var max_stack: int = 1
@export_range(0.0, 200.0, 0.01, "or_greater", "suffix:kg") var weight: float = 0.1
@export var icon: Texture2D
