extends SceneTree
## First step of draw_map.sh: writes the finished map as plain files for the drawing scripts.

const TERRAIN := "res://modules/world/data/terrain/"

var _folder := ""


func _initialize() -> void:
	_folder = OS.get_cmdline_user_args()[0].path_join("")
	_write.call_deferred()


func _write() -> void:
	for file in DirAccess.get_files_at(TERRAIN):
		var region: Resource = load(TERRAIN + file)
		var at: Vector2i = region.location
		var tint: Image = region.color_map.duplicate()
		tint.clear_mipmaps()
		_save("height_%d_%d" % [at.x, at.y], region.height_map.get_data())
		_save("control_%d_%d" % [at.x, at.y], region.control_map.get_data())
		_save("tint_%d_%d" % [at.x, at.y], tint.get_data())

	var scatter: MapScatter = load("res://modules/world/data/scatter.res")
	_save("starts", scatter.starts.to_byte_array())
	_save("items", scatter.items)

	var paths: MapPaths = load("res://modules/world/data/paths.res")
	var map := { "rivers": paths.rivers.map(_plain), "roads": paths.roads.map(_plain), "places": [] }
	for scene: String in ["home_valley", "city"]:
		var all: Node3D = load("res://modules/places/%s.tscn" % scene).instantiate()
		for thing: Node3D in all.get_children():
			map["places"].append({
				"what": thing.scene_file_path.get_file().get_basename(),
				"at": [thing.position.x, thing.position.z],
				"corners": _corners(thing),
			})
		all.free()
	_save("map.json", JSON.stringify(map).to_utf8_buffer())
	quit()


func _save(file: String, bytes: PackedByteArray) -> void:
	FileAccess.open(_folder + file, FileAccess.WRITE).store_buffer(bytes)


## The same river or road, with points as [x, y, z].
func _plain(path: Dictionary) -> Dictionary:
	var plain := path.duplicate()
	plain["points"] = Array(path["points"]).map(func(point: Vector3) -> Array: return [point.x, point.y, point.z])
	for key: String in ["widths", "bridge"]:
		if path.has(key):
			plain[key] = Array(path[key])
	return plain


## The four corners on the ground, x and z, of the box around everything you can see of it.
func _corners(thing: Node3D) -> Array:
	var box := AABB()
	for mesh: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var place := Transform3D.IDENTITY
		var node: Node3D = mesh
		while node != thing:
			place = node.transform * place
			node = node.get_parent()
		var own := place * mesh.get_aabb()
		box = own if box.size == Vector3.ZERO else box.merge(own)
	var corners := []
	for side: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var corner := thing.transform * (box.position + Vector3(side.x, 0.0, side.y) * box.size)
		corners.append([corner.x, corner.z])
	return corners
