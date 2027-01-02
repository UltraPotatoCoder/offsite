extends SceneTree
## Prints what Terrain3D offers, and the code of its shader.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for type: String in ["Terrain3DData", "Terrain3DRegion", "Terrain3DMaterial", "Terrain3DCollision", "Terrain3DInstancer"]:
		print("== ", type)
		for method: Dictionary in ClassDB.class_get_method_list(type, true):
			var arguments := ""
			for argument: Dictionary in method["args"]:
				arguments += "%s:%s, " % [argument["name"], type_string(argument["type"])]
			print("  %s(%s) -> %s  default %s" % [method["name"], arguments, type_string(method["return"]["type"]), method["default_args"]])
	var world: Node3D = load("res://modules/world/world.tscn").instantiate()
	root.add_child(world)
	await process_frame
	await process_frame
	var terrain: Terrain3D = world.get_node("Terrain")
	print("regions ", terrain.data.get_region_count(), " format ", terrain.data.get_regions_active()[0].get_maps())
	var region: Terrain3DRegion = terrain.data.get_regions_active()[0]
	print(region.location, " edited ", region.edited, " modified ", region.modified, " compressed ", region.compressed_color_map, " instances ", region.instances.size())
	print(terrain.data.region_locations)
	var file := FileAccess.open("user://terrain_shader.txt", FileAccess.WRITE)
	file.store_string(RenderingServer.shader_get_code(terrain.material.get_shader_rid()))
	file.close()
	print(ProjectSettings.globalize_path("user://terrain_shader.txt"))
	quit()
