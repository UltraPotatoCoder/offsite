extends Node
## Two copies of the game on one PC, in the 32 km world: start them both, one with --host.
## The players start 38 km apart, use a bike, a container and items there, come together and
## ride side by side. After each part both copies send what they see to the host, who compares.
##   --host          this copy hosts
##   --trick         each copy keeps its scene close to its own player
##   --quick         only the last part: side by side, the parked bike and the item
##   --pictures      also saves pictures where they meet (with a window)
##   --game-port=24571

const LEVEL := "res://modules/ground_stream/test/big_level.tscn"
const SPOT_H := Vector2(16384.0, 16384.0) # the copy of the map in the south-east corner
const SPOT_F := Vector2(-16384.0, -16384.0)
const PATIENCE := 25.0
## The most that two copies may differ when everything stands still, in metres.
const SAME := 0.02

var _is_host := false
var _options: Dictionary[String, String] = {}
var _level: Node
var _world: StreamWorld
var _inventories: Inventories
var _bike: Motorcycle
var _other_bike: Motorcycle
var _driver := RoadDriver.new()
var _problems := 0
var _arrived: Dictionary[String, int] = {}
var _views: Dictionary[String, Dictionary] = {}
var _watch: Motorcycle
var _watched: Array[Dictionary] = []
var _moved := 0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		_options[argument.trim_prefix("--").get_slice("=", 0)] = argument.get_slice("=", 1) if "=" in argument else "yes"
	_is_host = _options.has("host")
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 60
	process_priority = 1000
	Events.session_starting.connect(_build)
	Events.session_ended.connect(func(reason: String) -> void:
		if _options.has("host") or not _arrived.has("end"):
			printerr("  session ended: ", reason))
	Events.world_moved.connect(func(_by: Vector3) -> void: _moved += 1)
	_connect.call_deferred()
	_run()


## As Net does, but on a port of its own that only this PC can reach. So it never ends up in
## a game that somebody is playing, and the firewall has nothing to ask.
func _connect() -> void:
	var port := int(_options.get("game-port", "24571"))
	var peer := ENetMultiplayerPeer.new()
	if _is_host:
		peer.set_bind_ip("127.0.0.1")
		if peer.create_server(port, 3) != OK:
			printerr("FAILED: port taken")
			get_tree().quit(1)
			return
		Net._start_hosting(peer)
	else:
		Events.session_starting.emit()
		await get_tree().create_timer(2.0).timeout
		peer.create_client("127.0.0.1", port)
		multiplayer.multiplayer_peer = peer


func _build() -> void:
	_level = load(LEVEL).instantiate()
	_level.get_node("World").moves_back = _options.has("trick")
	add_child(_level)
	_world = _level.get_node("World")
	_inventories = _level.get_node("Inventories")
	# A second bike, added the way the level adds the first.
	var first: Motorcycle = _level.get_node("Motorcycle")
	var second: Motorcycle = preload("res://modules/motorcycle/motorcycle.tscn").instantiate()
	second.name = "Motorcycle2"
	_level.add_child(second)
	var spot := first.global_position + Vector3(3.0, 0.0, 3.0)
	spot.y = _world.ground_height(spot)
	second.place_at(Transform3D(first.global_basis, spot))
	var bags: BikeBags = preload("res://modules/inventory/bike_bags.tscn").instantiate()
	second.attach(bags)
	_inventories.add_bike(second.name, bags, second.add_fuel)
	_bike = first if _is_host else second
	_other_bike = second if _is_host else first
	# A crate at the end of each player's first ride.
	for far: Array in [["h", SPOT_H, [4, 2300.0, 3000.0]], ["f", SPOT_F, [0, 6150.0, 6650.0]]]:
		var line := RoadDriver.road(far[2][0], far[2][1], far[2][2], far[1])
		var crate: LootContainer = preload("res://modules/places/containers/crate.tscn").instantiate()
		crate.name = "TestCrate_" + far[0]
		_level.get_node("Places").add_child(crate)
		var way := (line[-1] - line[-2]).normalized()
		var at := line[-1] + way.orthogonal() * 3.0
		var place := WorldOrigin.to_here(Vector3(at.x, 0.0, at.y))
		place.y = _world.ground_height(place)
		crate.global_position = place
		_inventories.add_storage("test_" + far[0], crate.handle, crate.bag, crate.loot.roll)


func _process(_delta: float) -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _watch != null:
		_watched.append({ "t": Time.get_ticks_msec() / 1000.0, "place": WorldOrigin.to_world(_watch.global_position),
				"above": _watch.global_position.y - _world.ground.ground_height(_watch.global_position) })


func _run() -> void:
	if not await _until(func() -> bool: return _level != null and _players().size() == 2, "both players are there"):
		return _finish()
	await _together("joined")
	await _until(_world.is_settled, "the ground is loaded")

	if _options.has("quick"):
		_bike.ask_to_ride()
		await _until(_bike.is_ridden_by_me, "got on at the start")
	else:
		await _far_apart()

	await _side_by_side()


func _far_apart() -> void:
	var me := _player()
	_part("1. To opposite corners")
	_driver.line = RoadDriver.road(4, 2300.0, 3000.0, SPOT_H) if _is_host else RoadDriver.road(0, 6150.0, 6650.0, SPOT_F)
	_bike.ask_to_ride()
	await _until(_bike.is_ridden_by_me, "got on at the start")
	await _go_to(_driver.start(_world))
	await _together("at corners")
	await _compare("standing at the corners")

	_part("2. Each rides 500 to 700 m there, and gets off")
	await _ride(20.0)
	await _together("rode apart")
	await _compare("stopped after the ride")
	await _get_off(_bike)
	await _wait(2.0)
	_expect(me.is_on_floor(), "I stand on solid ground next to the bike (%.3f m above it)" % (me.global_position.y - _world.ground_height(me.global_position)))
	await _together("off")
	await _compare("both got off, bikes parked")

	# One at a time, so that it is clear whose actions they are. The friend is 38 km from the host.
	for turn: String in ["friend", "host"]:
		_part("3. The %s uses things, %s" % [turn, "38 km from the host" if turn == "friend" else "where the host is"])
		if (turn == "host") == _is_host:
			await _use_things("h" if _is_host else "f")
		await _together("used " + turn)
		await _compare("after the %s used things" % turn)

	_part("4. Both get on again")
	_expect(await _use(&"interact", _bike, "Ride"), "E finds my bike")
	await _until(_bike.is_ridden_by_me, "got on my bike again")
	await _together("on again")

	_part("5. To each other, at 500 m/s just above the ground, without jumping")
	# The Highway in the middle of the world.
	var ahead := RoadDriver.road(0, 5300.0, 5900.0, Vector2.ZERO, -1.2)
	var back := RoadDriver.road(0, 6500.0, 5906.0, Vector2.ZERO, -1.2)
	_driver = RoadDriver.new()
	_driver.line = ahead if _is_host else back
	await _tow(_driver.start(_world))
	await _together("towed")
	await _compare("600 m from the meeting place, each on their side")

	_part("6. Riding towards each other")
	_watch = _other_bike
	_watched.clear()
	await _ride(20.0)
	_watch = null
	_check_watched("the other, riding towards me")
	await _together("met")
	await _compare("met: standing next to each other")
	_measure_gap()
	await _picture("met")


func _side_by_side() -> void:
	_part("7. Side by side over two borders")
	_driver = RoadDriver.new()
	_driver.line = RoadDriver.road(0, 5940.0, 6050.0 if _options.has("quick") else 6900.0, Vector2.ZERO, 1.2 if _is_host else -1.2)
	if not _is_host:
		# The friend came from the other side, so turn around first.
		await _go_to(_driver.start(_world))
	else:
		await _go_to(_driver.start(_world))
	await _together("lined up")
	_watch = _other_bike
	_watched.clear()
	var apart := await _ride(18.0)
	_watch = null
	_check_watched("the other, riding next to me")
	printerr("  furthest apart on my screen while riding: %.1f m, %d squares crossed" % [apart, 2])
	await _together("rode together")
	await _compare("stopped next to each other")
	await _picture("side_by_side")

	_part("8. The friend parks, the host looks at it, gets on and rides off")
	if not _is_host:
		await _get_off(_bike)
	await _together("friend parked")
	await _compare("friend's bike parked")
	if _is_host:
		await _get_off(_bike)
		_stands_on_ground(_other_bike, "the friend's parked bike")
		await _walk_around(_bike, _other_bike)
		_expect(await _use(&"interact", _other_bike, "Ride"), "E finds the friend's bike")
		await _until(_other_bike.is_ridden_by_me, "the host got on the friend's bike")
		_other_bike.set_physics_process(false)
		for i in 180:
			await get_tree().physics_frame
			_other_bike.drive(0.4 if i < 90 else -0.6, 0.0, false, 1.0 / 60.0)
		_other_bike.set_physics_process(true)
		await _wait(1.0)
		await _get_off(_other_bike)
	await _together("swapped")
	await _compare("after the host rode the friend's bike")

	_part("9. One drops, the other takes")
	if not _is_host:
		# A bit away from the bikes.
		var away := Marker3D.new()
		add_child(away)
		away.global_position = _player().global_position + _bike.global_basis.z * 7.0
		await _walk_to(away, 0.5)
		if _count() == 0:
			_inventories._ask_to_give.rpc_id(1, &"fuel", 3)
			await _wait(0.5)
		var slot := _slot_with_something()
		_expect(slot.x >= 0, "the friend has something to drop")
		if slot.x >= 0:
			var bag := _inventories.bags_of(_inventories.my_holder())[slot.x]
			_inventories.drop(_inventories.my_holder(), slot, bag.items[slot.y], bag.counts[slot.y])
	await _wait(1.0)
	await _together("dropped for the other")
	await _compare("item on the ground between them")
	if _is_host and not _inventories._dropped.is_empty():
		var thing: DroppedItem = _inventories._dropped.values()[0]
		await _walk_to(thing, 0.9)
		_expect(await _use(&"interact", thing, "Take"), "E finds the friend's item")
		await _until(func() -> bool: return _inventories._dropped.is_empty(), "the host took it")
	await _together("taken")
	await _compare("at the end")
	_arrived["end"] = 2
	_finish()


# ------------------------------------------------------------------ actions

func _use_things(which: String) -> void:
	var me := _player()
	var crate: LootContainer = _level.get_node("Places/TestCrate_" + which)
	await _walk_to(crate)
	_expect(await _use(&"interact", crate, "Search"), "E finds the crate")
	await _until(func() -> bool: return _inventories._bags.has("storage_test_" + which), "the crate opened")
	await _until(func() -> bool: return _inventories._screen._window.visible, "the screen shows what is inside")
	printerr("    inside: ", _inventories._to_values("storage_test_" + which))
	_inventories.take_all("storage_test_" + which)
	await _wait(1.0)
	_expect(_inventories.bags_of("storage_test_" + which)[0].counts.all(func(n: int) -> bool: return n == 0), "took everything out of it")
	_inventories._screen.close()
	var before := _count()
	if before == 0:
		# It can be empty by chance.
		_inventories._ask_to_give.rpc_id(1, &"fuel", 3)
		await _wait(0.5)
		before = _count()
	var slot := _slot_with_something()
	var bag := _inventories.bags_of(_inventories.my_holder())[slot.x]
	var there := _inventories._dropped.size()
	_inventories.drop(_inventories.my_holder(), slot, bag.items[slot.y], bag.counts[slot.y])
	if await _until(func() -> bool: return _inventories._dropped.size() > there, "dropped something"):
		await _wait(0.5)
		var thing: DroppedItem = _inventories._dropped.values()[-1]
		var below := _player().get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(thing.global_position + Vector3.UP * 0.3, thing.global_position + Vector3.DOWN * 3.0, 1))
		_expect(not below.is_empty() and absf(thing.global_position.y - below["position"].y) < 0.05, "it lies on something solid (on %s)" % ("nothing" if below.is_empty() else str(below["collider"]).get_slice(":", 0)))
		_expect(await _use(&"interact", thing, "Take"), "E finds it")
		await _until(func() -> bool: return _inventories._dropped.size() == there, "picked it up")
		await _wait(0.5)
		_expect(_count() == before, "everything is back in the backpack (%d of %d)" % [_count(), before])
	await _walk_to(_bike)
	_expect(me.is_on_floor(), "still on solid ground")


## Uses what the E key would use now, if it belongs to this thing.
func _use(action: StringName, thing: Node, text: String) -> bool:
	var interactor := _player()._interactor
	var camera := _player()._pivot as PlayerCamera
	var found: Interactable
	for i in 90:
		# Look at it, because that decides between things that are close together.
		var way: Vector3 = (thing as Node3D).global_position + Vector3.UP * 0.4 - _player().global_position - Vector3.UP * 1.6
		_player().rotation.y = atan2(-way.x, -way.z)
		camera.rotation.x = atan2(way.y, Vector2(way.x, way.z).length())
		await get_tree().physics_frame
		found = interactor._targets.get(action)
		if found != null and thing.is_ancestor_of(found):
			_expect(found.text.begins_with(text), "the text is \"%s\"" % found.text)
			found.used.emit(multiplayer.get_unique_id())
			return true
	printerr("    E would use: ", found, ", I am %.1f m away" % _player().global_position.distance_to(thing.global_position))
	return false


func _walk_around(bike: Motorcycle, goal: Node3D) -> void:
	for metres: Array in [[-2.2, 0.0], [-2.2, 3.5]]:
		var point := Marker3D.new()
		add_child(point)
		point.global_position = bike.to_global(Vector3(metres[0], 0.0, metres[1]))
		await _walk_to(point, 0.4)
		point.queue_free()
	var behind := Marker3D.new()
	add_child(behind)
	behind.global_position = goal.to_global(Vector3(0.0, 0.0, 2.5))
	await _walk_to(behind, 0.4)
	behind.queue_free()
	await _walk_to(goal)


## Walks there in a straight line with the player's own body, up to 1.3 m away.
func _walk_to(thing: Node3D, near := 1.3) -> void:
	var me := _player()
	me.set_physics_process(false)
	for i in 600:
		var way := thing.global_position - me.global_position
		way.y = 0.0
		if way.length() < near:
			break
		await get_tree().physics_frame
		me.rotation.y = atan2(-way.x, -way.z)
		me.velocity = Vector3(way.normalized().x * 3.0, me.velocity.y - 9.8 / 60.0, way.normalized().z * 3.0)
		me.move_and_slide()
		# Around what is in the way.
		if me.get_real_velocity().length() < 0.5 and i > 10:
			me.velocity = me.basis.x * 3.0
			me.move_and_slide()
	me.velocity = Vector3.ZERO
	me.set_physics_process(true)


func _get_off(bike: Motorcycle) -> void:
	await _until(func() -> bool: return bike.get_speed() < 0.5 and bike.is_on_ground(), "the bike stands still")
	bike._ask_to_get_off.rpc_id(1, WorldOrigin.to_world(bike.net_position), bike.net_pose, bike.fuel)
	await _until(func() -> bool: return bike.rider_id == 0 and _player()._seat == null, "got off")


## Jumps, like the test menu does, and waits for the ground.
func _go_to(place: Transform3D) -> void:
	_bike.place_at(place)
	var from := Time.get_ticks_msec()
	await _wait(0.1)
	await _until(func() -> bool: return not _bike._needs_ground, "solid ground below after the jump")
	printerr("    solid ground after %.1f s" % ((Time.get_ticks_msec() - from) / 1000.0))
	await _until(_world.is_settled, "everything loaded there")
	await _wait(1.0)


func _ride(most: float) -> float:
	_bike.set_physics_process(false)
	var until := Time.get_ticks_msec() + 110000
	var apart := 0.0
	while Time.get_ticks_msec() < until:
		await get_tree().physics_frame
		if not _bike.is_ridden_by_me():
			_expect(false, "stayed on the bike")
			break
		if not _driver.ride(_bike, most, 1.0 / 60.0):
			break
		apart = maxf(apart, _bike.global_position.distance_to(_other_bike.global_position))
	_bike.set_physics_process(true)
	return apart


## Glides there above the ground, through every square on the way.
func _tow(goal: Transform3D) -> void:
	var target := WorldOrigin.to_world(goal.origin)
	_bike.set_physics_process(false)
	var missing := 0
	var steps := 0
	while true:
		await get_tree().physics_frame
		var here := WorldOrigin.to_world(_bike.global_position)
		var way := Vector3(target.x - here.x, 0.0, target.z - here.z)
		if way.length() < 10.0:
			break
		here += way.limit_length(500.0 / 60.0)
		var place := WorldOrigin.to_here(here)
		var ground := _world.ground.ground_height(place)
		steps += 1
		if is_nan(ground):
			missing += 1
		else:
			place.y = lerpf(_bike.global_position.y, maxf(ground, 0.0) + 40.0, 0.1)
		_bike._previous = _bike.global_transform
		_bike.global_position = place
		_bike.velocity = way.normalized() * 30.0
		_bike._send()
	_bike.velocity = Vector3.ZERO
	_bike.set_physics_process(true)
	printerr("    no ground yet below in %d of %d steps; the scene moved back %d times so far" % [missing, steps, _moved])
	await _go_to(Transform3D(goal.basis, WorldOrigin.to_here(target)))


# ------------------------------------------------------------------ checks

func _stands_on_ground(bike: Motorcycle, what: String) -> void:
	var off := bike.global_position.y - _world.ground_height(bike.global_position)
	_expect(absf(off) < 0.1, "%s stands on my ground (%.3f m above it)" % [what, off])


## The other bike as seen here: does it stay on my ground, and does it move without jumps.
func _check_watched(what: String) -> void:
	var lowest := INF
	var highest := -INF
	var most := 0.0
	var missing := 0
	for i in _watched.size():
		var above: float = _watched[i]["above"]
		if is_nan(above):
			missing += 1
			continue
		lowest = minf(lowest, above)
		highest = maxf(highest, above)
		if i > 0:
			var seconds: float = maxf(_watched[i]["t"] - _watched[i - 1]["t"], 0.016)
			most = maxf(most, (_watched[i]["place"] as Vector3).distance_to(_watched[i - 1]["place"]) / seconds)
	printerr("    %s: between %.2f and %.2f m above my ground, fastest move %.0f m/s, %d frames, no ground there in %d" % [what, lowest, highest, most, _watched.size(), missing])
	_expect(lowest > -0.5 and highest < 2.0, "%s stays on the ground on my screen" % what)


func _measure_gap() -> void:
	var gap := _bike.global_position - _other_bike.global_position
	printerr("    the two bikes are %.2f m apart, %.2f m in height" % [gap.length(), absf(gap.y)])
	_expect(gap.length() < 15.0, "we are in the same spot")


## What this copy sees, in world positions.
func _view() -> Dictionary:
	var seen := {}
	for bike: Motorcycle in [_level.get_node("Motorcycle"), _level.get_node("Motorcycle2")]:
		seen[bike.name] = WorldOrigin.to_world(bike.global_position)
		seen[bike.name + " drawn"] = WorldOrigin.to_world((bike.get_node("Visual") as Node3D).global_position)
		seen[bike.name + " turned"] = -bike.global_basis.z
		seen[bike.name + " rider"] = bike.rider_id
	for player in _players():
		seen["player %d" % (player.slot + 1)] = WorldOrigin.to_world(player.global_position)
	for number in _inventories._dropped:
		var thing: DroppedItem = _inventories._dropped[number]
		seen["item %d" % number] = WorldOrigin.to_world(thing.global_position)
		seen["item %d is" % number] = "%d %s" % [thing.count, thing.item]
	for holder in _inventories._bags:
		seen["in " + holder] = str(_inventories._to_values(holder))
	return seen


func _compare(moment: String) -> void:
	# Long enough for the last messages and for the smoothing to come to rest.
	await _wait(2.5)
	_take_view.rpc_id(1, moment, _view())
	if not _is_host:
		await _together("compared " + moment)
		return
	await _until(func() -> bool: return _views.has(moment) and _views[moment].size() == 2, "both views arrived")
	var mine: Dictionary = _views[moment][1]
	var others: Dictionary = {}
	for peer: int in _views[moment]:
		if peer != 1:
			others = _views[moment][peer]
	var most := 0.0
	var where := ""
	for key: String in mine:
		if not others.has(key):
			_expect(false, "%s: only the host has %s" % [moment, key])
		elif mine[key] is Vector3:
			var off := (mine[key] as Vector3).distance_to(others[key])
			if off > most:
				most = off
				where = key
			if off > SAME:
				_expect(false, "%s: %s differs by %.3f m, host sees %s and friend %s" % [moment, key, off, mine[key], others[key]])
		elif mine[key] != others[key]:
			_expect(false, "%s: %s is %s for the host and %s for the friend" % [moment, key, mine[key], others[key]])
	for key: String in others:
		if not mine.has(key):
			_expect(false, "%s: only the friend has %s" % [moment, key])
	printerr("  SAME on both, %s: %d things, most apart %.1f mm (%s). The players are %.2f km apart" % [moment, mine.size(), most * 1000.0, where,
			(mine["player 1"] as Vector3).distance_to(mine["player 2"]) / 1000.0])
	await _together("compared " + moment)


@rpc("any_peer", "call_local", "reliable")
func _take_view(moment: String, seen: Dictionary) -> void:
	if not _views.has(moment):
		_views[moment] = {}
	_views[moment][multiplayer.get_remote_sender_id()] = seen


func _picture(label: String) -> void:
	if _options.has("pictures") and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://modules/ground_stream/results/coop_%s_%s.png" % [label, "host" if _is_host else "friend"])


# ------------------------------------------------------------------ small things

func _count() -> int:
	var total := 0
	for bag in _inventories.bags_of(_inventories.my_holder()):
		for n in bag.counts:
			total += n
	return total


func _slot_with_something() -> Vector2i:
	var bags := _inventories.bags_of(_inventories.my_holder())
	for b in bags.size():
		for s in bags[b].items.size():
			if not bags[b].is_free(s):
				return Vector2i(b, s)
	return Vector2i(-1, -1)


func _players() -> Array[CapsulePlayer]:
	var found: Array[CapsulePlayer] = []
	found.assign(_level.get_node("Players").get_children())
	return found


func _player() -> CapsulePlayer:
	return _level.get_node("Players/%d" % multiplayer.get_unique_id())


func _part(title: String) -> void:
	printerr("%.0f s  %s" % [Time.get_ticks_msec() / 1000.0, title])


func _expect(good: bool, what: String) -> void:
	if not good:
		_problems += 1
	printerr("    %s %s" % ["ok  " if good else "FAIL", what])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Waits until both copies have come this far.
func _together(moment: String) -> void:
	_arrive.rpc(moment)
	var until := Time.get_ticks_msec() + 180000
	while _arrived.get(moment, 0) < 2:
		if Time.get_ticks_msec() > until or not Net.is_online():
			printerr("FAILED: the other copy never came to: ", moment)
			get_tree().quit(1)
			return
		await get_tree().process_frame


@rpc("any_peer", "call_local", "reliable")
func _arrive(moment: String) -> void:
	_arrived[moment] = _arrived.get(moment, 0) + 1


func _until(condition: Callable, what: String) -> bool:
	var until := Time.get_ticks_msec() + int(PATIENCE * 1000.0)
	while not condition.call():
		if Time.get_ticks_msec() > until:
			_expect(false, what)
			return false
		await get_tree().process_frame
	return true


func _finish() -> void:
	printerr("RESULT co-op %s, %s: %s" % ["host" if _is_host else "friend", "with the centre trick" if _options.has("trick") else "without the centre trick", "OK" if _problems == 0 else "%d FAILED" % _problems])
	if _is_host:
		await _wait(1.0)
	get_tree().quit(mini(_problems, 1))
