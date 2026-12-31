extends Node
## Plays the real game in one of several windows and checks what each player sees.
## Started by tests/run_all.sh: the first copy hosts, the others join by themselves.

const MAIN := preload("res://game/main.tscn")
const WAIT_SECONDS := 20.0

var _expected := 2
var _screenshot := ""


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--players="):
			_expected = argument.get_slice("=", 1).to_int()
		elif argument.begins_with("--screenshot="):
			_screenshot = argument.get_slice("=", 1)
	add_child(MAIN.instantiate())
	_run()


func _run() -> void:
	if not await _until(func() -> bool: return _players().size() == _expected):
		_finish("saw %d of %d players" % [_players().size(), _expected])
		return

	var mine: CapsulePlayer = _player(multiplayer.get_unique_id())
	var starts := {}
	for player in _players():
		starts[player.name] = Vector2(player.position.x, player.position.z)
	await get_tree().create_timer(1.0).timeout
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if DisplayServer.get_name() == "headless":
		# There is no mouse to capture without a window, so move the body directly.
		mine.position -= mine.basis.z * 4.0
	else:
		Input.action_press("move_forward")
		await get_tree().create_timer(1.0).timeout
		Input.action_release("move_forward")

	var everyone_moved := func() -> bool:
		return _players().all(func(player: CapsulePlayer) -> bool:
			return Vector2(player.position.x, player.position.z).distance_to(starts[player.name]) > 2.0)
	if not await _until(everyone_moved):
		_finish("did not see every player move")
		return

	# The last player to join moves the time slider, and everyone must see it change.
	if mine.slot == _expected - 1:
		for entry in TestMenu.buttons:
			if entry["label"] == "Time of day":
				entry["action"].call(17.5)
	var climate: Climate = find_child("Climate", true, false)
	if not await _until(func() -> bool: return absf(climate.hour - 17.5) < 0.1):
		_finish("sees %.1f o'clock instead of 17.5" % climate.hour)
		return

	if not _screenshot.is_empty():
		await get_tree().create_timer(1.0).timeout
		get_viewport().get_texture().get_image().save_png(
				_screenshot.path_join("player_%d.png" % (mine.slot + 1)))

	# The host leaves first, and everyone else must land back on the start screen.
	await get_tree().create_timer(2.0).timeout
	if multiplayer.is_server():
		Events.leave_requested.emit()
	elif not await _until(func() -> bool: return not Net.is_online()):
		_finish("was not told that the host left")
		return
	await get_tree().process_frame
	_finish("" if _players().is_empty() else "players stayed after the session ended")


func _players() -> Array[CapsulePlayer]:
	var found: Array[CapsulePlayer] = []
	found.assign(find_children("*", "CapsulePlayer", true, false))
	return found


func _player(peer_id: int) -> CapsulePlayer:
	for player in _players():
		if player.peer_id == peer_id:
			return player
	return null


func _until(condition: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + int(WAIT_SECONDS * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			return false
		await get_tree().process_frame
	return true


func _finish(problem: String) -> void:
	print("coop check: %s" % ("OK" if problem.is_empty() else "FAILED, " + problem))
	get_tree().quit(0 if problem.is_empty() else 1)
