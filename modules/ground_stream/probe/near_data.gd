extends SceneTree
## Checks how Terrain3D behaves when its own data holds only the few squares near the camera.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for after in [false, true]:
		for update in [false, true]:
			await _try(after, update)
	quit()


func _try(after: bool, update: bool) -> void:
	print("== spacing set %s entering the tree, update_maps %s" % ["after" if after else "before", update])
	var camera := Camera3D.new()
	camera.position = Vector3(1024, 300, 1024)
	root.add_child(camera)
	camera.make_current()
	var terrain := Terrain3D.new()
	if not after:
		terrain.vertex_spacing = 2.0
		terrain.region_size = 1024
	terrain.mesh_lods = 8
	terrain.tessellation_level = 6
	terrain.material = load("res://modules/art/ground/ground_material.tres").duplicate()
	terrain.assets = load("res://modules/art/ground/ground.tres")
	terrain.set_camera(camera)
	root.add_child(terrain)
	if after:
		terrain.vertex_spacing = 2.0
		terrain.region_size = 1024
	var regions: Array[Terrain3DRegion] = []
	for i in 9:
		var region: Terrain3DRegion = ResourceLoader.load("res://modules/world/data/terrain/terrain3d_0%d_0%d.res" % [i % 3, i / 3], "", ResourceLoader.CACHE_MODE_IGNORE)
		region.location = Vector2i(i % 3 - 1, i / 3 - 1)
		regions.append(region)
		terrain.data.add_region(region, false)
	print("spacing ", terrain.vertex_spacing, " region's ", regions[0].vertex_spacing, " size ", terrain.region_size)
	if update:
		_time("update_maps", terrain.data.update_maps.bind(Terrain3DRegion.TYPE_MAX, false))
	_check(terrain, regions)
	for i in 5:
		await physics_frame
	_ray(Vector3(1024, 0, 1024))
	_time("shift", func() -> void:
		for region in regions:
			terrain.data.remove_region(region, false)
		for region in regions:
			region.location += Vector2i(1, 0)
			region.deleted = false
			terrain.data.add_region(region, false))
	if update:
		_time("update_maps", terrain.data.update_maps.bind(Terrain3DRegion.TYPE_MAX, false))
	_check(terrain, regions)
	camera.position.x += 2048.0
	_time("collision rebuild", terrain.collision.update.bind(Vector2i(2147483647, 2147483647), true))
	await physics_frame
	await physics_frame
	_ray(Vector3(3072, 0, 1024))
	terrain.queue_free()
	camera.queue_free()
	await process_frame


func _check(terrain: Terrain3D, regions: Array[Terrain3DRegion]) -> void:
	var line := "heights "
	for region in regions:
		line += "%.1f/%.1f " % [terrain.data.get_height(Vector3(region.location.x * 2048.0 + 500.0, 0, region.location.y * 2048.0 + 500.0)),
				region.height_map.get_pixel(250, 250).r]
	print(line)


func _ray(place: Vector3) -> void:
	var query := PhysicsRayQueryParameters3D.create(place + Vector3.UP * 2000.0, place + Vector3.DOWN * 500.0)
	var hit := root.get_world_3d().direct_space_state.intersect_ray(query)
	print("solid ground at ", hit.get("position", "NOTHING"))


func _time(label: String, action: Callable) -> void:
	var from := Time.get_ticks_usec()
	action.call()
	print("%-28s %.2f ms" % [label, (Time.get_ticks_usec() - from) / 1000.0])
