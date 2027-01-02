extends SceneTree
## Makes the kinds and the square files out of what the world module has now.
##
##   godot --headless --path . --script res://modules/foliage/build/split_scatter.gd
##
## Kinds that are there already stay as they are, so they can be changed by hand.

const KINDS := "res://modules/foliage/kinds/"
const SQUARES := "res://modules/foliage/squares/"
const MODELS := "res://modules/art/foliage/"


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SQUARES))
	var names := PackedStringArray()
	for id in ScatterTypes.LIST.size():
		names.append(ScatterTypes.LIST[id].get("name", ""))
		if id > 0 and not ResourceLoader.exists(KINDS + names[id] + ".tres"):
			ResourceSaver.save(_kind(id), KINDS + names[id] + ".tres")
	var map: MapScatter = load("res://modules/world/data/scatter.res")
	var across := MapScatter.TILES / FoliageSquare.TILES
	var total := 0
	var bytes := 0
	for z in across:
		for x in across:
			var square := _square(map, Vector2i(x, z), names)
			var path := "%s%d_%d.res" % [SQUARES, x, z]
			ResourceSaver.save(square, path, ResourceSaver.FLAG_COMPRESS)
			total += square.items.size() / FoliageSquare.BYTES
			bytes += FileAccess.open(path, FileAccess.READ).get_length()
	print("%d kinds, %d squares, %d plants of %d, %.1f MB" % [names.size() - 1, across * across, total,
			map.items.size() / MapScatter.BYTES, bytes / 1048576.0])
	quit(0 if total == map.items.size() / MapScatter.BYTES else 1)


func _square(map: MapScatter, place: Vector2i, names: PackedStringArray) -> FoliageSquare:
	var square := FoliageSquare.new()
	square.kinds = names
	for z in FoliageSquare.TILES:
		for x in FoliageSquare.TILES:
			var tile := place * FoliageSquare.TILES + Vector2i(x, z)
			var index := tile.y * MapScatter.TILES + tile.x
			square.starts.append(square.items.size() / FoliageSquare.BYTES)
			square.items.append_array(map.items.slice(map.starts[index] * MapScatter.BYTES, map.starts[index + 1] * MapScatter.BYTES))
	square.starts.append(square.items.size() / FoliageSquare.BYTES)
	return square


## With the distances and shapes of scatter.gd.
func _kind(id: int) -> FoliageKind:
	var type := ScatterTypes.LIST[id]
	var kind := FoliageKind.new()
	kind.near_model = load("%s%s_0.res" % [MODELS, type["name"]])
	kind.simple_model = load("%s%s_1.res" % [MODELS, type["name"]])
	if type.has("far"):
		kind.sheet = load(MODELS + "far_trees.png")
		kind.picture = id - 1
		kind.picture_width = type["picture"]
		kind.picture_from_size = 1.3 if id >= 12 else 0.0
	else:
		kind.grow_in = 0.35
	if type.has("post"):
		var post := CylinderShape3D.new()
		post.radius = type["post"].x
		post.height = type["post"].y
		kind.shape = post
		kind.shape_up = post.height / 2.0
	elif type.has("rock"):
		# A box with its corners cut off, close enough to stand on and bump into.
		var half: Vector3 = type["rock"]
		var points := PackedVector3Array()
		for x: float in [-1.0, 1.0]:
			for y: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					points.append(half * Vector3(x, y * 0.5, z * 0.6))
					points.append(half * Vector3(x * 0.6, y * 0.5, z))
					points.append(half * Vector3(x * 0.55, y, z * 0.55))
		var rock := ConvexPolygonShape3D.new()
		rock.points = points
		kind.shape = rock
		kind.shape_up = half.y * 0.6
	return kind
