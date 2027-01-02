@tool
class_name BuildingBlueprint
extends Node3D
## A building made of parts, to change by hand in the editor. Press Bake to turn it into the
## model that the game uses: one mesh for close by, one for small things, one for far away, and
## the solid shapes. However many parts there are, the model stays just as cheap to draw.

const Library := preload("res://modules/places/kit/library.gd")
const Shapes := preload("res://modules/places/kit/shapes.gd")
const OUTPUT := "res://modules/places/kit/built/"

@export var palette: BuildingPalette:
	set(value):
		if palette and palette.changed.is_connected(_refresh):
			palette.changed.disconnect(_refresh)
		palette = value
		if palette and Engine.is_editor_hint():
			palette.changed.connect(_refresh)
		_refresh()
## The simple model takes over at this distance, in metres.
@export var near := 170.0
## Small things are gone at this distance.
@export var small_things := 60.0
## Beyond this distance the building is not drawn.
@export var far := 2500.0
@export_tool_button("Bake", "Bake") var bake_button := _bake_and_say


## Makes the model and returns a line about its size.
func bake(model_name := "", colours: BuildingPalette = null) -> String:
	if model_name.is_empty():
		model_name = scene_file_path.get_file().get_basename() if scene_file_path else String(name).to_snake_case()
	if not colours:
		colours = palette if palette else BuildingPalette.new()
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	var body := StaticBody3D.new()
	body.name = model_name.to_pascal_case()
	var report := "%-22s" % model_name
	var solids: Array[Dictionary] = []
	for is_far: bool in [false, true]:
		var kit := Shapes.new()
		kit.simple = is_far
		_draw_parts(self, Transform3D.IDENTITY, kit, colours)
		if is_far:
			report += _add(body, kit.build(Library.materials()), model_name, "far", near, far, true)
		else:
			solids = kit.solids
			report += _add(body, kit.build(Library.materials()), model_name, "near", 0.0, near, true)
			report += _add(body, kit.build_details(Library.materials()), model_name, "small", 0.0, small_things, false)
	for i in solids.size():
		var solid := CollisionShape3D.new()
		solid.name = "Solid%d" % (i + 1)
		solid.shape = solids[i]["shape"]
		solid.transform = (solids[i]["place"] as Transform3D).orthonormalized()
		body.add_child(solid)
		solid.owner = body
	var scene := PackedScene.new()
	scene.pack(body)
	ResourceSaver.save(scene, OUTPUT + model_name + ".tscn")
	body.free()
	return report + "%4d solids" % solids.size()


func _add(body: Node3D, mesh: ArrayMesh, model_name: String, level: String, from: float, until: float, has_shadow: bool) -> String:
	if mesh.get_surface_count() == 0:
		return ""
	var path := "%s%s_%s.res" % [OUTPUT, model_name, level]
	mesh.resource_name = model_name
	ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	var model := MeshInstance3D.new()
	model.name = level.capitalize()
	model.mesh = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE)
	model.visibility_range_begin = from
	model.visibility_range_end = until
	if not has_shadow:
		model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(model)
	model.owner = body
	var count := 0
	for surface in mesh.get_surface_count():
		count += maxi(mesh.surface_get_array_index_len(surface), 0) / 3
	return "%7d %s (%d)" % [count, level, mesh.get_surface_count()]


func _draw_parts(node: Node, place: Transform3D, kit: Shapes, colours: BuildingPalette) -> void:
	for child in node.get_children():
		var here := place
		if child is Node3D:
			if not (child as Node3D).visible:
				continue
			here = place * (child as Node3D).transform
		if child is BuildingPart:
			kit.start(child, here, colours, hash(String(child.name)))
			Library.draw(child.part, kit)
		_draw_parts(child, here, kit, colours)


func _bake_and_say() -> void:
	print(bake())


func _refresh() -> void:
	if Engine.is_editor_hint() and is_inside_tree():
		for part: BuildingPart in find_children("*", "BuildingPart"):
			part.refresh()
