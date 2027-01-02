extends Node3D
## Adds a kind of plant with one new file and shows it, without the ground or the world
## module. Checks that it is drawn and solid, also after everything moved.

const KIND := "res://modules/foliage/kinds/zz_check.tres"
const FOLDER := "user://plant_check"


func _ready() -> void:
	# The one new file.
	var kind: FoliageKind = load("res://modules/foliage/kinds/boulder.tres").duplicate()
	ResourceSaver.save(kind, KIND)
	# One square with a single one of them, of size 2, in the middle of its first tile.
	var square := FoliageSquare.new()
	square.kinds = PackedStringArray(["zz_check"])
	square.starts.resize(FoliageSquare.TILES * FoliageSquare.TILES + 1)
	square.starts.fill(1)
	square.starts[0] = 0
	square.items.resize(8)
	square.items.encode_u16(0, 32768)
	square.items.encode_u16(2, 32768)
	square.items.encode_u16(4, 2000) # height 0
	square.items.encode_u8(7, 171)
	DirAccess.make_dir_recursive_absolute(FOLDER)
	ResourceSaver.save(square, FOLDER + "/0_0.res")
	var camera := Camera3D.new()
	camera.position = Vector3(64, 3, 80)
	add_child(camera)
	var plants := Foliage.new()
	plants.folder = FOLDER
	add_child(plants)
	DirAccess.remove_absolute(KIND)
	plants.show_square(Vector2i.ZERO, Vector2i.ZERO, Vector3.ZERO)
	for i in 60:
		await get_tree().physics_frame
	_check("at first", Vector3(64, 0, 64))
	var by := Vector3(-4096, 0, 2048)
	camera.position += by
	plants.move_by(by)
	for i in 3:
		await get_tree().physics_frame
	_check("after moving", Vector3(64, 0, 64) + by)
	plants.drop_square(Vector2i.ZERO)
	for i in 5:
		await get_tree().physics_frame
	_check("after dropping the square, nothing expected", Vector3(64, 0, 64) + by)
	get_tree().quit()


func _check(when: String, place: Vector3) -> void:
	var query := PhysicsRayQueryParameters3D.create(place + Vector3.UP * 50.0, place + Vector3.DOWN * 50.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	print("%s: solid at %s, drawn %d triangles" % [when, hit.get("position", "nothing"),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
