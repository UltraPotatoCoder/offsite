extends Node3D
## Shows every part with its name, in rows. Fly around with WASD and the mouse.

const Library := preload("res://modules/places/kit/library.gd")
const Shapes := preload("res://modules/places/kit/shapes.gd")
const ROW := 70.0


func _ready() -> void:
	var at := Vector3.ZERO
	var deepest := 0.0
	for part_name in Library.names():
		var part := BuildingPart.new()
		part.part = part_name
		var kit := Shapes.new()
		kit.start(part, Transform3D.IDENTITY, BuildingPalette.new(), hash(part_name))
		part.free()
		Library.draw(part_name, kit)
		var box := AABB()
		for mesh: ArrayMesh in [kit.build(Library.materials()), kit.build_details(Library.materials())]:
			if mesh.get_surface_count() > 0:
				var model := MeshInstance3D.new()
				model.mesh = mesh
				add_child(model)
				box = mesh.get_aabb() if box.size == Vector3.ZERO else box.merge(mesh.get_aabb())
				model.set_meta("new", true)
		if at.x + box.size.x > ROW:
			at = Vector3(0, 0, at.z + deepest + 4.0)
			deepest = 0.0
		var place := at - Vector3(box.position.x, minf(box.position.y, 0.0) if box.position.y < -2.0 else 0.0, box.position.z)
		for child in get_children():
			if child.has_meta("new"):
				(child as Node3D).position = place
				child.remove_meta("new")
		var label := Label3D.new()
		label.text = part_name
		label.font_size = 96
		label.outline_size = 24
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = at + Vector3(box.size.x / 2.0, 0.3, box.size.z + 0.8)
		add_child(label)
		at.x += box.size.x + 2.0
		deepest = maxf(deepest, box.size.z)
