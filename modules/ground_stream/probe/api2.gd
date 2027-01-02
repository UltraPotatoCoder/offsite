extends SceneTree
func _init() -> void:
	for c in ["Terrain3DCollision", "Terrain3DData"]:
		print("== ", c)
		for m in ClassDB.class_get_method_list(c, true):
			print(m["name"], "(", ", ".join(m["args"].map(func(a): return a["name"] + ":" + type_string(a["type"]))), ") ", type_string(m["return"]["type"]))
		for p in ClassDB.class_get_property_list(c, true):
			print("  .", p["name"])
	quit()
