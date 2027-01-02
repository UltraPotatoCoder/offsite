class_name BikeBags
extends Node3D
## The side bags and rear roll on a motorcycle. They stay with the bike, and E opens them.
## The level puts this on the bike, and Inventories keeps what is inside.

signal opened

## The bags this bike starts with.
@export var bags: Array[BagData] = []


func _ready() -> void:
	$Handle.used.connect(func(_peer_id: int) -> void: opened.emit())
