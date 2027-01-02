extends Node3D
## Several copies of the game ride together and check what each one sees.
## Started by tests/run_all.sh: the first copy hosts, the others join by themselves.
## The last player joins late, after the others are already riding.

const PLAYER := preload("res://modules/player/capsule_player.tscn")
const WAIT_SECONDS := 25.0

var _expected := 2
var _late := false


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--players="):
			_expected = argument.get_slice("=", 1).to_int()
		elif argument == "--late":
			_late = true
	$PlayerSpawner.spawn_function = _create_player
	Events.session_started.connect(func(is_host: bool) -> void: if is_host: _add_player(1))
	Events.player_joined.connect(_add_player)
	if _late:
		await get_tree().create_timer(5.0).timeout
	Net.quick_play()
	_run()


func _run() -> void:
	var others := _expected if _late else _expected - 1
	if not await _until(func() -> bool: return _players().size() == others):
		_finish("saw %d players" % _players().size())
		return
	var me := multiplayer.get_unique_id()
	var my_slot := 0
	for player in _players():
		if player.peer_id == me:
			my_slot = player.slot
	var bike: Motorcycle = $Bikes.get_child(my_slot)
	bike.ask_to_ride()
	if not await _until(bike.is_ridden_by_me):
		_finish("could not get on")
		return
	# Nobody can take a bike that someone is riding.
	($Bikes.get_child(0 if my_slot != 0 else 1) as Motorcycle).ask_to_ride()
	if not await _until(func() -> bool: return _riders().size() == _expected):
		_finish("saw %d of %d riders" % [_riders().size(), _expected])
		return
	await get_tree().create_timer(1.0).timeout
	for player in _players():
		if _bike_of(player) == null or player.global_position.distance_to(_bike_of(player).global_position) > 1.5:
			_finish("a rider does not sit on their bike")
			return

	# Everyone stands up, and has to be seen standing.
	for player in _players():
		if player.peer_id == me:
			player.is_standing = true
	if not await _until(func() -> bool: return _players().all(func(player: CapsulePlayer) -> bool:
			return player.get_node("Survivor").hips_transform().origin.y > 1.15)):
		_finish("did not see everyone stand up")
		return

	# Updates from someone who is not the rider have to be dropped, as when they arrive late.
	for other: Motorcycle in _riders():
		if other != bike:
			for i in 10:
				other._receive_state.rpc(Vector3(0, 500, 0), Vector4.ZERO, Vector3.ZERO, Vector2.ZERO, 0.0)
	await get_tree().create_timer(0.5).timeout
	if _riders().any(func(seen: Motorcycle) -> bool: return seen.position.y > 1.0):
		_finish("a player moved someone else's bike")
		return

	# Dust and tyre marks are made on each PC from what it hears about the wheels.
	var rolling := {}
	Events.wheel_rolled.connect(func(wheel: Node3D, _place: Vector3, _up: Vector3, speed: Vector3, _slip: float, _leader: Node3D) -> void:
		if speed.length() > 1.0:
			rolling[wheel] = true)
	bike.set_physics_process(false)
	for i in 90:
		await get_tree().physics_frame
		bike.drive(0.8, 0.0, false, 1.0 / 60.0)
	if not await _until(func() -> bool: return $Bikes.get_children().slice(0, _expected).all(
			func(seen: Motorcycle) -> bool: return seen.position.z < -4.0)):
		_finish("did not see every bike move")
		return
	if rolling.size() != _expected * 2:
		_finish("saw %d of %d wheels roll" % [rolling.size(), _expected * 2])
		return
	# Ride into the wall. Everyone has to see everyone fall, and then get up.
	var fallen := {}
	for i in 600:
		await get_tree().physics_frame
		if bike.is_ridden_by_me():
			bike.drive(1.0, 0.0, false, 1.0 / 60.0)
		for player in _players():
			if player.is_down and player.get_node("Survivor").is_falling():
				fallen[player.peer_id] = true
	if fallen.size() != _expected:
		_finish("saw %d of %d players fall" % [fallen.size(), _expected])
		return
	if not await _until(func() -> bool: return _riders().is_empty() and _players().all(
			func(player: CapsulePlayer) -> bool: return not player.is_down and player.position.y < 0.3)):
		_finish("did not see everyone get up")
		return
	for seen: Motorcycle in $Bikes.get_children().slice(0, _expected):
		if absf(seen.lean) < 1.0:
			_finish("a crashed bike is not on its side")
			return
	await get_tree().create_timer(4.0).timeout
	_finish("")


func _add_player(peer_id: int) -> void:
	if multiplayer.is_server():
		$PlayerSpawner.spawn({ "peer_id": peer_id, "slot": _players().size() })


func _create_player(data: Dictionary) -> Node:
	var player: CapsulePlayer = PLAYER.instantiate()
	player.name = str(data["peer_id"])
	player.peer_id = data["peer_id"]
	player.slot = data["slot"]
	player.position = Vector3(data["slot"] * 4.0 - 7.5, 0.1, 0.0)
	return player


func _players() -> Array[CapsulePlayer]:
	var found: Array[CapsulePlayer] = []
	found.assign($Players.get_children())
	return found


func _riders() -> Array[Node]:
	return $Bikes.get_children().filter(func(bike: Motorcycle) -> bool: return bike.rider_id != 0)


func _bike_of(player: CapsulePlayer) -> Motorcycle:
	for bike: Motorcycle in _riders():
		if bike.rider_id == player.peer_id:
			return bike
	return null


func _until(condition: Callable) -> bool:
	var deadline := Time.get_ticks_msec() + int(WAIT_SECONDS * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			return false
		await get_tree().process_frame
	return true


func _finish(problem: String) -> void:
	print("ride coop check: %s" % ("OK" if problem.is_empty() else "FAILED, " + problem))
	get_tree().quit(0 if problem.is_empty() else 1)
