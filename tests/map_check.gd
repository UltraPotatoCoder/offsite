extends Node
## The "Test it" check of Step 1 in the real game: flies from the west edge of the map to
## the east edge, then jumps to every place in the test menu. It needs a window and a
## graphics card, and takes about a minute:
##
##   godot --path . res://tests/map_check.tscn -- --screenshots=C:/some/folder

const MAIN := preload("res://game/main.tscn")
const FLY_SPEED := 400.0
const FLY_ABOVE := 60.0
## A frame longer than this is felt as a freeze.
const FREEZE_SECONDS := 0.1

var _folder := ""
var _problems := PackedStringArray()


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--screenshots="):
			_folder = argument.get_slice("=", 1)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	add_child(MAIN.instantiate())
	_run()


func _run() -> void:
	var player: CapsulePlayer
	while player == null:
		await get_tree().process_frame
		player = find_child("1", true, false) as CapsulePlayer
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var world: World = find_child("World", true, false)
	await get_tree().create_timer(2.0).timeout

	_check_rivers(world)

	player.flying = true
	player.look_towards(-PI / 2.0)
	player.position = Vector3(-8150.0, 100.0, 480.0)
	await get_tree().create_timer(1.0).timeout
	var worst := 0.0
	var frames := 0
	var started := Time.get_ticks_usec()
	var before := started
	while player.position.x < 8140.0:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var delta := (now - before) / 1000000.0
		before = now
		worst = maxf(worst, delta)
		frames += 1
		player.position.x += FLY_SPEED * delta
		var ground := maxf(world.ground_height(player.position), 0.0) + FLY_ABOVE
		player.position.y = lerpf(player.position.y, ground, 1.0 - exp(-2.0 * delta))
	var average := frames / ((before - started) / 1000000.0)
	print("picture size: %s" % get_viewport().get_texture().get_size())
	print("edge to edge: %d frames per second on average, longest frame %.0f ms" % [average, worst * 1000.0])
	if worst > FREEZE_SECONDS:
		_problems.append("froze for %.2f s in flight" % worst)
	player.flying = false

	for entry in TestMenu.buttons.duplicate():
		if entry["group"] == "Go to":
			await _visit(entry, player, world)
	print("map check: %s" % ("OK" if _problems.is_empty() else "FAILED, " + ", ".join(_problems)))
	get_tree().quit(0 if _problems.is_empty() else 1)


func _visit(entry: Dictionary, player: CapsulePlayer, world: World) -> void:
	entry["action"].call()
	var started := Time.get_ticks_msec()
	for i in 3:
		await get_tree().process_frame
	while not world.is_settled() and Time.get_ticks_msec() - started < 5000:
		await get_tree().process_frame
	var settled := Time.get_ticks_msec() - started
	await get_tree().create_timer(1.0).timeout
	var frames := Engine.get_frames_drawn()
	var since := Time.get_ticks_usec()
	await get_tree().create_timer(0.5).timeout
	var speed := (Engine.get_frames_drawn() - frames) * 1000000.0 / (Time.get_ticks_usec() - since)
	var over := player.position.y - world.ground_height(player.position)
	print("%-18s all there after %4d ms, %3d frames per second" % [entry["label"], settled, speed])
	# Up to 3 m, because you may land on a rock.
	if over < -1.0 or over > 3.0:
		_problems.append("%s: the player is %.1f m from the ground" % [entry["label"], over])
	if speed < 60.0:
		_problems.append("%s: only %d frames per second" % [entry["label"], speed])
	if not _folder.is_empty():
		get_viewport().get_texture().get_image().save_jpg(_folder.path_join(str(entry["label"]).to_snake_case() + ".jpg"), 0.92)


## The bridges are there, and nothing dams a river: not a bridge, a road or a hill.
func _check_rivers(world: World) -> void:
	var bridges := world.get_node("Bridges").get_child_count()
	if bridges == 0:
		_problems.append("there are no bridges")
	var paths: MapPaths = load("res://modules/world/data/paths.res")
	var points := 0
	for river in paths.rivers:
		if river["dry"]:
			continue
		for point: Vector3 in river["points"]:
			points += 1
			var over := world.ground_height(point) - point.y
			if not over <= 0.0: # also catches missing ground, which is not a number
				_problems.append("%s is blocked at (%d, %d), %.1f m over the water" % [river["name"], point.x, point.z, over])
	print("%d bridges, water checked at %d points" % [bridges, points])
