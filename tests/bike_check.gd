extends Node
## Rides the bike over the test ground without a window and checks how it behaves.

const TEST := preload("res://modules/motorcycle/test/bike_test.tscn")
const STEP := 1.0 / 60.0

var _problems := 0
var _ground: Node3D
var _bike: Motorcycle
var _player: CapsulePlayer


func _ready() -> void:
	_ground = TEST.instantiate()
	add_child(_ground)
	_bike = _ground.get_node("Motorcycle")
	_player = _ground.get_node("Player")
	await _steps(5)
	_expect(absf(_bike.position.y) < 0.05, "a parked bike stands on the ground")

	_bike.ask_to_ride()
	await _steps(2)
	_expect(_bike.is_ridden_by_me(), "the player can get on")
	_expect(_player.position.y > 0.7, "the player sits on the bike")
	# From here on this check holds the controls.
	_bike.set_physics_process(false)

	await _check_flat()
	await _check_ground()
	await _check_obstacles()
	await _check_handling()
	await _check_water()
	await _check_standing()
	await _check_slip()
	await _check_wobble()
	await _check_grounds()
	await _check_fuel()

	_bike.place_at(Transform3D.IDENTITY)
	await _ride(0.5, 0.0, 0.0)
	_bike._ask_to_get_off.rpc_id(1, _bike.net_position, _bike.net_pose, _bike.fuel)
	await _steps(5)
	_expect(_bike.rider_id == 0 and _player.position.y < 0.3, "the player can get off")
	_expect(_player.position.distance_to(_bike.position) < 2.5, "the player stands next to the bike")
	await _check_falls()
	print("bike check: %s" % ("OK" if _problems == 0 else "%d FAILED" % _problems))
	get_tree().quit(mini(_problems, 1))


func _check_flat() -> void:
	await _ride(1.0, 0.0, 0.0)
	_expect(absf(_bike.position.y) < 0.03 and _bike.velocity.length() < 0.05, "it stands still without input")
	await _ride(1.5, 1.0, 0.0)
	_expect(_bike.get_speed() > 8.0, "it speeds up")
	_expect(_bike.position.z < -5.0 and absf(_bike.position.x) < 0.1, "it goes straight ahead")
	await _ride(1.5, -1.0, 0.0)
	_expect(_bike.get_speed() < 0.5, "it brakes")
	await _ride(1.5, -1.0, 0.0)
	_expect(_bike.get_speed() < -1.0 and _bike.get_speed() > -3.5, "it rolls back slowly")

	_bike.place_at(Transform3D(Basis.IDENTITY, Vector3(0, 0, 10)))
	await _ride(1.5, 0.6, 0.0)
	await _ride(1.0, 0.2, 1.0)
	_expect(_bike.position.x > 1.0 and _bike.rotation.y < -0.5, "it turns right")
	_expect(_bike.lean > 0.2, "it leans into the turn")


func _check_ground() -> void:
	# Bumps, then hills in several directions, watching every step.
	for turn: float in [0.0, 0.8, 1.6, 2.2, 3.2, 4.0, 4.8, 5.6]:
		_bike.place_at(Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO))
		var deepest := 0.0
		var steepest := 0.0
		for i in 600:
			await get_tree().physics_frame
			_bike.drive(0.7, 0.0, false, STEP)
			var place := _bike.position
			for hub: float in [-0.8, 0.8]:
				var tyre := _bike.to_global(Vector3(0.0, _bike.data.bump_travel, hub))
				deepest = maxf(deepest, _ground.height_at(tyre.x, tyre.z) - tyre.y)
			steepest = maxf(steepest, absf(_bike.rotation.x))
			if maxf(absf(place.x), absf(place.z)) > 110.0:
				break
		print("direction %.1f: distance %.0f m, below ground %.2f m, pitch %.0f degrees" % [
				turn, _bike.position.length(), deepest, rad_to_deg(steepest)])
		_expect(deepest < 0.4, "it stays above the ground")
		_expect(_bike.is_ridden_by_me(), "nobody falls off on the hills")
		_expect(steepest < 1.1, "it does not tip over")
		_expect(_bike.position.length() > 60.0, "it gets over the hills")
		if not _bike.is_ridden_by_me():
			_bike.ask_to_ride()
			await _steps(5)


func _check_obstacles() -> void:
	_bike.place_at(Transform3D(Basis.IDENTITY, Vector3(-13, 0, 4)))
	await _ride(3.0, 0.4, 0.0)
	_expect(_bike.position.z < -6.0, "it climbs a kerb")
	_bike.place_at(Transform3D(Basis(Vector3.UP, PI), Vector3(-14, 0, 10)))
	await _ride(3.0, 0.6, 0.0)
	_expect(_bike.position.z < 15.7 and _bike.position.y < 0.6, "a wall stops it")
	_bike.place_at(Transform3D(Basis.IDENTITY, Vector3(14, 0, 14)))
	var highest := 0.0
	var flying := 0
	for i in 200:
		await get_tree().physics_frame
		_bike.drive(1.0, 0.0, false, STEP)
		highest = maxf(highest, _bike.position.y)
		flying += 0 if _bike.is_on_ground() else 1
	_expect(highest > 2.4 and flying > 10, "it jumps off a ramp")
	print("ramp: %.1f m high, %.1f s in the air" % [highest, flying * STEP])


func _check_handling() -> void:
	_bike.place_at(Transform3D(Basis.IDENTITY, Vector3(6, 0, 20)))
	await _ride(0.1, 0.0, 0.0)
	_bike.velocity = Vector3(0, 0, -20)
	var from := _bike.position
	var dive := 0.0
	for i in 150:
		await get_tree().physics_frame
		_bike.drive(-1.0, 0.0, false, STEP)
		dive = minf(dive, _bike.rotation.x)
		if _bike.get_speed() < 0.3:
			break
	var distance := _bike.position.distance_to(from)
	print("stops from 72 km/h in %.0f m, nose dives %.1f degrees" % [distance, -rad_to_deg(dive)])
	_expect(distance > 12.0 and distance < 24.0, "it stops in a short distance")
	_expect(dive < -0.02 and dive > -0.2, "the nose dives a little")
	await _ride(0.25, -1.0, 0.0)
	_expect(absf(_bike.get_speed()) < 0.3, "it stays stopped before it rolls back")

	for speed: float in [4.0, 10.0, 16.0]:
		_bike.place_at(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(8, 0, 0)))
		await _ride(0.1, 0.0, 0.0)
		_bike.velocity = Vector3(-speed, 0, 0)
		await _ride(0.4, 0.1, 1.0)
		var yaw := _bike.rotation.y
		var before := _bike.position
		await _ride(0.4, 0.1, 1.0)
		var turned := absf(angle_difference(yaw, _bike.rotation.y))
		var radius := _bike.position.distance_to(before) / maxf(turned, 0.001)
		print("at %.0f km/h it turns in a %.1f m circle, leaning %.0f degrees" % [
				speed * 3.6, radius, rad_to_deg(_bike.lean)])
		_expect(radius < maxf(3.0, speed * speed / 13.0), "it turns tightly at %.0f m/s" % speed)
		_expect(_bike.lean > 0.2 and _bike.lean < 0.6, "it leans, but not too far")
		await _ride(0.6, 0.1, 0.0)
		_expect(absf(_bike.lean) < 0.1, "it comes back up after a corner")


func _check_water() -> void:
	# Straight through the middle of the pond, which is deeper than the bike.
	_bike.place_at(Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(5, 0, 7.5)))
	var farthest := 0.0
	for i in 400:
		await get_tree().physics_frame
		_bike.drive(1.0, 0.0, false, STEP)
		farthest = maxf(farthest, _bike.position.x)
	_expect(farthest < 23.0, "deep water stops it, at %.1f" % farthest)
	_expect(_bike.is_ridden_by_me(), "nobody falls off in the water")
	# The edge is shallow.
	_bike.place_at(Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(12, 0, 14.0)))
	var slowest := INF
	for i in 400:
		await get_tree().physics_frame
		_bike.drive(1.0, 0.0, false, STEP)
		if _bike._front_depth > 0.1:
			slowest = minf(slowest, _bike.get_speed())
		if _bike.position.x > 32.0:
			break
	_expect(_bike.position.x > 32.0, "it gets through shallow water")
	_expect(slowest < 9.0, "shallow water slows it, to %.1f m/s" % slowest)
	# Dropped in the middle, it goes back to the bank.
	var dry := _bike._last_dry.origin
	_bike.global_position = Vector3(23, 0, 7.5)
	_bike.velocity = Vector3.ZERO
	await _ride(3.0, 0.0, 0.0)
	_expect(_bike.position.distance_to(dry) < 1.0, "it comes back out of deep water")


func _check_standing() -> void:
	_bike.place_at(Transform3D(Basis.IDENTITY, Vector3(6, 0, 20)))
	await _ride(1.0, 0.5, 0.0)
	var survivor: Survivor = _player.get_node("Survivor")
	var sitting := survivor.hips_transform().origin.y - _bike.position.y
	for kmh: float in [20.0, 45.0, 80.0]:
		await _check_rider_lean(survivor, kmh)
	_bike.place_at(Transform3D(Basis.IDENTITY, Vector3(6, 0, 20)))
	await _ride(1.0, 0.3, 0.0)
	var press := InputEventAction.new()
	press.action = "stand_on_bike"
	press.pressed = true
	Input.parse_input_event(press)
	await _ride(0.6, 0.3, 0.0)
	_expect(survivor.hips_transform().origin.y - _bike.position.y > sitting + 0.2, "the rider stands up")
	for kmh: float in [20.0, 45.0, 80.0]:
		await _check_rider_lean(survivor, kmh)
	# Back to the start, because it would roll on into the wall.
	_bike.place_at(Transform3D(Basis.IDENTITY, Vector3(6, 0, 20)))
	Input.parse_input_event(press)
	await _ride(0.6, 0.0, 0.0)
	_expect(not _player.is_standing, "the rider sits down again")


## Holds a speed through a turn to each side. The rider leans 5 degrees when slow and
## 10 when fast, and the bike leans further.
func _check_rider_lean(survivor: Survivor, kmh: float) -> void:
	var chest: Node3D = survivor.find_child("Chest")
	for side: float in [-1.0, 1.0]:
		_bike.place_at(Transform3D(Basis.IDENTITY, Vector3(6, 0, 20)))
		await _ride(0.1, 0.0, 0.0)
		for i in 55:
			var ahead := -_bike.global_basis.z
			_bike.velocity += ahead * (kmh / 3.6 - _bike.velocity.dot(ahead))
			await _ride(STEP * 1.01, 0.0, side)
		var tipped := rad_to_deg(asin(-chest.global_basis.x.normalized().y)) * side
		if side > 0.0:
			print("at %.0f km/h the bike leans %.0f degrees and the rider %.1f" % [kmh, rad_to_deg(_bike.lean), tipped])
		_expect(_bike.lean * side > 0.4, "the bike leans at %.0f km/h" % kmh)
		if kmh < 30.0:
			_expect(tipped > 3.0 and tipped < 5.2, "a slow rider leans at most 5 degrees")
		elif kmh > 60.0:
			_expect(tipped > 8.0 and tipped < 10.2, "a fast rider leans at most 10 degrees")
		else:
			_expect(tipped > 5.2 and tipped < 9.8, "the limit grows smoothly with speed")
		_expect_holding(survivor)


func _expect_holding(survivor: Survivor) -> void:
	for i in 4:
		var limb: Node3D = survivor.find_child(["HandLeft", "HandRight", "FootLeft", "FootRight"][i])
		_expect(limb.global_position.distance_to(_bike._holds[i].global_position) < (0.12 if i < 2 else 0.17),
				"the %s stays in place" % limb.name)


## The back slips in a corner, less when standing up.
func _check_slip() -> void:
	var slips: Array[float] = []
	var marks := { "front": 0.0, "rear": 0.0 }
	var watch := func(_wheel: Node3D, _place: Vector3, _up: Vector3, _speed: Vector3, slip: float, leader: Node3D) -> void:
		var which := "front" if leader == null else "rear"
		marks[which] = maxf(marks[which], slip)
	for stands: bool in [false, true]:
		_player.is_standing = stands
		_bike.place_at(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(20, 0, 0)))
		await _ride(0.6, 0.0, 0.0)
		_bike.velocity = Vector3(-14, 0, 0)
		await _ride(0.2, 0.4, 1.0)
		# Being put at speed in one step is not wheel spin.
		_bike._gain = 0.0
		Events.wheel_rolled.connect(watch)
		await _ride(0.8, 0.4, 1.0)
		Events.wheel_rolled.disconnect(watch)
		slips.append(rad_to_deg(_bike._slide_angle()))
	_player.is_standing = false
	print("sitting slips %.1f degrees, standing %.1f" % [slips[0], slips[1]])
	print("slip for the tracks: front %.2f, rear %.2f" % [marks.front, marks.rear])
	_expect(slips[0] > 4.0 and slips[0] < 15.0, "the back slips a little")
	_expect(slips[1] > 0.0 and slips[1] < slips[0] * 0.5, "it slips less when standing")
	_expect(marks.rear > marks.front and marks.rear < 0.5, "the tracks show a little slip of the rear wheel")


## The back wheel wobbles only at high speed, on sand and snow, with the rider sitting.
func _check_wobble() -> void:
	var sand: float = await _wobble_on(Motorcycle.SAND, 28.0, false)
	var snow: float = await _wobble_on(Motorcycle.SNOW, 28.0, false)
	var dirt: float = await _wobble_on(2, 28.0, false)
	var slow: float = await _wobble_on(Motorcycle.SAND, 16.0, false)
	var standing: float = await _wobble_on(Motorcycle.SAND, 28.0, true)
	_player.is_standing = false
	Motorcycle.ground_kind = Callable()
	print("the back wheel wobbles %.2f degrees on sand and %.2f on snow" % [sand, snow])
	_expect(sand > 0.2 and sand < 1.0 and snow > 0.2 and snow < 1.0, "it wobbles a little on sand and snow")
	_expect(is_zero_approx(dirt), "it does not wobble on dirt")
	_expect(is_zero_approx(slow), "it does not wobble when slow")
	_expect(is_zero_approx(standing), "it does not wobble when the rider stands")


## Rides straight ahead on one kind of ground. Returns how far the back wheel turns, in
## degrees, and expects the rest of the bike to stay still.
func _wobble_on(ground: int, speed: float, stands: bool) -> float:
	Motorcycle.ground_kind = func(_place: Vector3) -> int: return ground
	_player.is_standing = stands
	_bike.place_at(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(20, 0, 0)))
	await _ride(0.6, 0.0, 0.0)
	_bike.velocity = Vector3(-speed, 0, 0)
	var most := 0.0
	var turned := 0.0
	for i in 80:
		_bike.velocity = _bike.velocity.normalized() * speed
		await _ride(STEP * 1.01, 0.0, 0.0)
		most = maxf(most, absf(_bike._wobble))
		turned = maxf(turned, absf(angle_difference(_bike.rotation.y, PI / 2.0)) + absf(_bike.lean))
	_expect(turned < 0.02 and absf(_bike.position.z) < 0.2, "the rest of the bike stays still")
	return rad_to_deg(most)


## Soft ground is slower and turns wider than the road.
func _check_grounds() -> void:
	var speeds: Dictionary[int, float] = {}
	var turns: Dictionary[int, float] = {}
	for ground: int in [8, 2, 4, 6, 7]:
		Motorcycle.ground_kind = func(_place: Vector3) -> int: return ground
		_bike.place_at(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(20, 0, 0)))
		await _ride(0.6, 0.0, 0.0)
		await _ride(1.5, 1.0, 0.0)
		speeds[ground] = _bike.get_speed()
		_bike.velocity = Vector3(-14, 0, 0)
		await _ride(0.4, 0.2, 1.0)
		var yaw := _bike.rotation.y
		await _ride(0.4, 0.2, 1.0)
		turns[ground] = absf(angle_difference(yaw, _bike.rotation.y))
		print("ground %d: %.1f m/s after 1.5 s, turns %.0f degrees in 0.4 s" % [
				ground, speeds[ground], rad_to_deg(turns[ground])])
	Motorcycle.ground_kind = Callable()
	_expect(speeds[6] < speeds[7] and speeds[6] < speeds[4] and speeds[4] < speeds[2], "mud and sand are slower")
	_expect(turns[7] < turns[4] and turns[4] < turns[2] and turns[2] < turns[8], "the road holds best and snow least")


func _check_fuel() -> void:
	var tank := _bike.data.tank_size
	_expect(_bike.fuel < tank and _bike.fuel > tank * 0.5, "riding uses fuel")
	_bike.add_fuel(tank)
	_expect(is_equal_approx(_bike.fuel, tank), "the tank can be filled up")
	_expect(is_zero_approx(_bike.add_fuel(5.0)), "a full tank takes no more")
	_expect(is_equal_approx(_bike.add_fuel(-tank), -tank) and _bike.fuel == 0.0, "the tank can be emptied")
	_bike.place_at(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(20, 0, 0)))
	await _ride(0.6, 0.0, 0.0)
	await _ride(3.0, 1.0, 0.0)
	_expect(_bike.get_speed() > 0.5 and _bike.get_speed() < 2.0, "without fuel it only goes at walking speed")
	_bike.add_fuel(tank)


func _check_falls() -> void:
	_player.position = Vector3(3, 1.5, 3)
	await _steps(60)
	_expect(not _player.is_down and _player.health == 100.0, "a small drop does nothing")
	_player.position = Vector3(3, 9, 3)
	await _steps(100)
	_expect(_player.is_down, "a big drop knocks the player down")
	_expect(_player.health < 100.0 and _player.health > 75.0, "it hurts a little")
	await _steps(480)
	_expect(not _player.is_down and _player.position.y < 0.3, "the player gets up again")

	var health := _player.health
	_bike.place_at(Transform3D(Basis(Vector3.UP, PI), Vector3(-14, 0, -18)))
	_bike.ask_to_ride()
	await _steps(2)
	await _ride(4.0, 1.0, 0.0)
	_expect(_bike.rider_id == 0 and _player.is_down, "hitting a wall fast throws the rider off")
	_expect(_player.health < health, "a crash hurts")
	await _steps(480)
	_expect(not _player.is_down, "the player gets up after a crash")
	_expect(_player.position.distance_to(_bike.position) < 25.0, "the player is still near the bike")
	_expect(is_zero_approx(Falls.damage(20.0, 1.0)) and Falls.damage(20.0, 0.5) < Falls.damage(20.0),
			"gear can reduce the damage")


func _ride(seconds: float, throttle: float, steer: float) -> void:
	for i in int(seconds / STEP):
		await get_tree().physics_frame
		_bike.drive(throttle, steer, false, STEP)


func _steps(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _expect(passed: bool, what: String) -> void:
	if not passed:
		_problems += 1
		printerr("FAILED: %s (at %.1v, %.1f m/s)" % [what, _bike.position, _bike.get_speed()])
