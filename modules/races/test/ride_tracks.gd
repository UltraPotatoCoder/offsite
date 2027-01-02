extends "res://modules/big_map/test/ride_island.gd"
## Press F6 here to ride the real tracks on the island, with their start lines. Keys 4 and 5
## go to them. Build the island first: see modules/big_map/README.md. It can also ride by
## itself, with the arguments in ride_island.gd:
##
##   godot --headless --fixed-fps 60 res://modules/races/test/ride_tracks.tscn -- "--ride=Dune Run" --laps=3


func _ready() -> void:
	super()
	if not Island.is_built():
		return
	var races: RaceTracks = preload("res://modules/races/race_tracks.tscn").instantiate()
	races.ground_height = _island.ground_height
	add_child(races)
	races.add_tracks_of((load(Island.DATA + "paths.res") as MapPaths).roads)
