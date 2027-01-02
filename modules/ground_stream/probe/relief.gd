extends Node
## Does the relief buffer use the changed shader?


func _ready() -> void:
	var ground := GroundStream.new()
	ground.window = 3
	ground.assets = load("res://modules/art/ground/ground.tres")
	ground.material = load("res://modules/art/ground/ground_material.tres")
	ground.origin = Vector2i(28, 28)
	var camera := Camera3D.new()
	camera.position = Vector3(1000, 100, 1000)
	add_child(camera)
	add_child(ground)
	while not ground.is_settled():
		await get_tree().process_frame
	var look := ground.terrain.material
	for rid: RID in [look.get_material_rid(), look.get_buffer_material_rid()]:
		print(rid, " away ", RenderingServer.material_get_param(rid, "_square_away").slice(0, 4) if RenderingServer.material_get_param(rid, "_square_away") != null else null,
				" map set ", RenderingServer.material_get_param(rid, "_region_map").count(0))
	print("main changed ", "_square_away" in RenderingServer.shader_get_code(look.get_shader_rid()), ", buffer changed ", "_square_away" in RenderingServer.shader_get_code(look.get_buffer_shader_rid()))
	print("override on ", look.shader_override_enabled, " ", look.buffer_shader_override_enabled, " terrain's ", ground.terrain.buffer_shader_override_enabled)
	get_tree().quit()
