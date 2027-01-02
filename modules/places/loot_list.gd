class_name LootList
extends Resource
## What can be found in one type of place. The lists are in modules/places/loot.

## How many finds there are in one box or car. 0 means that it can be empty.
@export_range(0, 12) var fewest := 0
@export_range(0, 12) var most := 3
@export var finds: Array[LootFind] = []


## Rolls the dice. Returns an item id and a count for each find.
func roll() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var random := RandomNumberGenerator.new()
	var chances := PackedFloat32Array(finds.map(func(find: LootFind) -> float: return find.chance))
	for i in random.randi_range(fewest, most):
		var find := finds[random.rand_weighted(chances)]
		found.append({ "item": find.item, "count": random.randi_range(1, find.most) })
	return found
