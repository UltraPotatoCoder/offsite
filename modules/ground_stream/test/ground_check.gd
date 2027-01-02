extends Node3D
## Compares the solid ground with ground_height, near the places where the co-op test stands.
## --game does the same on today's map.

var _world: World


func _ready() -> void:
	var game := "--game" in OS.get_cmdline_user_args()
	var middle := Vector2.ZERO if game else Vector2(16384, 16384)
	var line := RoadDriver.road(4, 2300.0, 3010.0, middle)
	_world = load("res://modules/world/world.tscn").instantiate() if game else StreamWorld.new()
	add_child(_world)
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	for part: int in [0, line.size() / 2, line.size() - 1]:
		var spot := Vector3(line[part].x, 0.0, line[part].y)
		spot.y = _world.ground_height(spot) + 2.0
		camera.position = spot
		_world.set_solid_around(camera)
		for i in 20000:
			await get_tree().physics_frame
			if i > 30 and _world.is_settled():
				break
		for i in 20:
			await get_tree().physics_frame
		var most := 0.0
		var total := 0.0
		var count := 0
		var where := Vector3.ZERO
		for x in range(-20, 21):
			for z in range(-20, 21):
				var place := spot + Vector3(x * 0.53, 0.0, z * 0.53)
				var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(place + Vector3.UP * 30, place + Vector3.DOWN * 60, 1))
				if hit.is_empty() or hit["collider"] != _world.terrain and not "Terrain" in str(hit["collider"]):
					continue
				var off: float = hit["position"].y - _world.ground_height(place)
				total += absf(off)
				count += 1
				if absf(off) > absf(most):
					most = off
					where = place
		print("at %s: %d rays, solid ground minus ground_height: average %.3f, most %.3f m" % [spot.round(), count, total / maxi(count, 1), most])
	get_tree().quit()
