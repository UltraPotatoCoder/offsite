extends SceneTree
func _init() -> void:
	var paths: MapPaths = load("res://modules/world/data/paths.res")
	for job: Array in [[0, 3600.0, 9000.0, 200.0], [1, 16800.0, 18800.0, 100.0]]:
		var points: PackedVector3Array = paths.roads[job[0]]["points"]
		var bridge: PackedByteArray = paths.roads[job[0]]["bridge"]
		var at := 0.0
		var next: float = job[1]
		var line := ""
		for i in range(1, points.size()):
			at += Vector2(points[i].x - points[i-1].x, points[i].z - points[i-1].z).length()
			if at >= next and at < job[2]:
				line += "%d:(%d,%d,%d)%s " % [at, points[i].x, points[i].y, points[i].z, "B" if bridge[i] else ""]
				next += job[3]
		print(line)
	quit()
