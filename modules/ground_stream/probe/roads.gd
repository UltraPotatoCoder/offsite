extends SceneTree
## Lists for each road where it crosses the borders of squares, and what is a bridge.
func _init() -> void:
	var paths: MapPaths = load("res://modules/world/data/paths.res")
	for r in paths.roads.size():
		var road := paths.roads[r]
		var points: PackedVector3Array = road["points"]
		var bridge: PackedByteArray = road["bridge"]
		var at := 0.0
		var said := ""
		var bridges := 0
		for i in points.size():
			if i > 0:
				at += Vector2(points[i].x - points[i-1].x, points[i].z - points[i-1].z).length()
				var a := Vector2i((Vector2(points[i-1].x, points[i-1].z) / 2048.0).floor())
				var b := Vector2i((Vector2(points[i].x, points[i].z) / 2048.0).floor())
				if a != b:
					said += " %d(%d,%d>%d,%d%s)" % [at, a.x, a.y, b.x, b.y, " BRIDGE" if bridge[i] else ""]
			bridges += bridge[i]
		print("%d %s paved=%s width=%.0f n=%d length=%.0f bridgepoints=%d from %s to %s crossings:%s" % [r, road["name"], road["paved"], road["width"], points.size(), at, bridges, points[0].round(), points[-1].round(), said])
	quit()
