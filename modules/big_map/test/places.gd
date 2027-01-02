extends RefCounted
## Where the number keys take you in the test scenes: 0 is where the players start, 1 to 3 are
## the cities, 4 and 5 the dirt bike tracks, and 6 to 9 villages.

const Layout := preload("res://modules/big_map/build/layout.gd")
const Tracks := preload("res://modules/big_map/build/tracks.gd")


## Each is x, z and the way to look in degrees, where 0 is north and 90 is east.
static func all() -> Array[Vector3]:
	var start: Vector2 = Layout.START["at"]
	var places: Array[Vector3] = [Vector3(start.x, start.y, Layout.START["heading"])]
	for size: int in [3, 0, 1]:
		if size == 0:
			for track in Tracks.TRACKS:
				places.append(Vector3(track["at"].x, track["at"].y, track["heading"]))
			continue
		for town in Layout.TOWNS:
			if town["size"] == size:
				places.append(Vector3(town["at"].x, town["at"].y, 0.0))
	return places


## The number of the key that was pressed, or -1.
static func asked_for(event: InputEvent) -> int:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode < KEY_0 or key.keycode > KEY_9:
		return -1
	return key.keycode - KEY_0
