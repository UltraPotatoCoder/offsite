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

	_bike.place_at(Transform3D.IDENTITY)
	await _ride(0.5, 0.0, 0.0)
	_bike._ask_to_get_off.rpc_id(1, _bike.net_position, _bike.net_pose)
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
	for turn: float in [0.0, 0.8, 1.6, 2.4, 3.2, 4.0, 4.8, 5.6]:
		_bike.place_at(Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO))
		var deepest := 0.0
		var steepest := 0.0
		for i in 600:
			await get_tree().physics_frame
			_bike.drive(0.5, 0.0, false, STEP)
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
