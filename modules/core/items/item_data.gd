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

@export_group("Using it up")
## How much of the food and water bars it fills, and how much health it gives back.
@export_range(0.0, 100.0) var food := 0.0
@export_range(0.0, 100.0) var water := 0.0
@export_range(0.0, 100.0) var heals := 0.0
## How long it makes you sick, in seconds.
@export_range(0.0, 600.0) var sickness := 0.0
## The id of what stays behind, such as the empty bottle.
@export var leaves: StringName

@export_group("Turning into something else")
## The id of what it becomes when it is boiled, and when it is filled at a river.
@export var boils_into: StringName
@export var fills_into: StringName

@export_group("Putting it down")
## The scene that stands in the world once it is put down. Its root is a PlacedThing.
@export_file_path("*.tscn") var placed_scene := ""


func can_be_used_up() -> bool:
	return food > 0.0 or water > 0.0 or heals > 0.0


func can_be_placed() -> bool:
	return not placed_scene.is_empty()


## What a double click on it does, or empty when it does nothing.
func use_text() -> String:
	if can_be_placed():
		return "put it down"
	if not can_be_used_up():
		return ""
	match category:
		Category.FOOD:
			return "eat it"
		Category.DRINK:
			return "drink it"
	return "use it"
