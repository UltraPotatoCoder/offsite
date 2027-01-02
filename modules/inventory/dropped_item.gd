class_name DroppedItem
extends Node3D
## Items on the ground, as a small bundle until every item has its own model. E picks it up.

signal picked_up

const SIZE := Vector3(0.34, 0.24, 0.26)

var item: StringName
var count := 0

var _handle := Interactable.new()
var _material := StandardMaterial3D.new()


func _init() -> void:
	var mesh := BoxMesh.new()
	mesh.size = SIZE
	_material.roughness = 0.9
	mesh.material = _material
	var bundle := MeshInstance3D.new()
	bundle.mesh = mesh
	bundle.position.y = SIZE.y / 2.0
	bundle.visibility_range_end = 150.0
	add_child(bundle)

	var ball := SphereShape3D.new()
	ball.radius = 1.0
	var reach := CollisionShape3D.new()
	reach.shape = ball
	_handle.add_child(reach)
	_handle.prompt_position = Vector3(0.0, 0.5, 0.0)
	_handle.used.connect(func(_peer_id: int) -> void: picked_up.emit())
	add_child(_handle)


func show_item(id: StringName, how_many: int) -> void:
	item = id
	count = how_many
	var data := Items.get_item(id)
	_material.albedo_color = InventorySlot.COLOURS[data.category]
	_handle.text = "Take %s" % data.display_name + (" x%d" % count if count > 1 else "")
