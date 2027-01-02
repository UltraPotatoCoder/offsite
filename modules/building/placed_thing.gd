class_name PlacedThing
extends StaticBody3D
## Something that a player put down in the world, such as a tent. To add another one, make a
## scene with this script on its root, and name that scene in the placed_scene of an item.
##
## Its origin is on the ground, in the middle. What players can do with it depends on which
## of these children it has:
## - Pack, an Interactable, packs it up again.
## - Bed, an Interactable, is for sleeping. It needs WakeUp, a Marker3D, for where the player
##   stands afterwards.

## The player on this PC used Pack or Bed.
signal packed_up
signal slept_in

## How much room it needs: width, height and length.
@export var size := Vector3(2.0, 1.3, 2.6)

## The item that it was before, and will be again.
var item: StringName


func _ready() -> void:
	if has_node("Pack"):
		($Pack as Interactable).used.connect(func(_peer_id: int) -> void: packed_up.emit())
	if is_bed():
		($Bed as Interactable).used.connect(func(_peer_id: int) -> void: slept_in.emit())


func is_bed() -> bool:
	return has_node("Bed")


## Where somebody stands after sleeping here.
func wake_up_place() -> Transform3D:
	var place: Transform3D = $WakeUp.global_transform
	# Upright, also when it stands on a slope.
	return Transform3D(Basis(Vector3.UP, place.basis.get_euler().y), place.origin)


## Makes it see-through, and nothing bumps into it or can use it. For choosing a place.
func become_preview(paint: Material) -> void:
	collision_layer = 0
	for handle: Interactable in find_children("*", "Interactable", true, false):
		handle.enabled = false
	for model: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		model.material_override = paint
		model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
