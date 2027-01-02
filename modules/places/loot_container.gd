class_name LootContainer
extends Node3D
## Something to search, such as a crate, a shelf or a car. The scenes in containers add this to
## a model. The level passes them on to Inventories, which keeps what is inside.

const GROUP := &"loot_containers"

## Which bag it is: a file in modules/inventory/bags, which has its name and number of slots.
@export var bag: StringName
## What can be inside. A place can give it another list than usual.
@export var loot: LootList

@onready var handle: Interactable = $Handle


func _ready() -> void:
	add_to_group(GROUP)
