extends Node3D
## Checks the animals without a window. Run it faster than real time:
##
##   godot --headless --fixed-fps 60 res://modules/animals/test/animal_check.tscn

const LAND := preload("res://modules/animals/test/animal_land.gd")
const WILDLIFE := preload("res://modules/animals/wildlife.tscn")
const DEER := 0
const RABBIT := 1
const WOLF := 2

var _problems := 0
var _wildlife: Wildlife
## Where the pretend player is, and from how far they are heard. Empty when there is nobody.
var _player: Array[SenseTarget] = []
var _bites := 0
## The deepest water, and the furthest from the ground, that an animal was seen in.
var _deepest := -INF
var _off_ground := 0.0
var _through_wall := false


func _ready() -> void:
	LAND.add_wall(self)
	await get_tree().physics_frame
	await _check_grazing()
	await _check_fleeing()
	await _check_hunting()
	await _check_wall()
	await _check_pack_and_prey()
	await _check_spawning()
	_expect(_deepest <= 0.45, "nobody walks into deep water (%.2f m)" % _deepest)
	_expect(_off_ground < 0.01, "everybody stays on the ground (%.2f m)" % _off_ground)
	_expect(not _through_wall, "nobody walks through the wall")
	print("animal check: %s" % ("OK" if _problems == 0 else "%d FAILED" % _problems))
	get_tree().quit(mini(_problems, 1))


func _check_grazing() -> void:
	_start()
	var herd := _wildlife.add_group(Vector3(0.0, 0.0, 40.0), DEER)
	var from := herd.map(func(deer: Animal) -> Vector3: return deer.position)
	await _wait(40.0)
	var walked := 0
	for i in herd.size():
		var deer: Animal = herd[i]
		if deer.position.distance_to(from[i]) > 2.0:
			walked += 1
		_expect(deer.position.distance_to(Vector3(0.0, 0.0, 40.0)) < 70.0, "a deer stays near its herd")
		_expect(deer.mood in [Animal.Mood.GRAZE, Animal.Mood.ROAM], "a deer is calm when nobody is there")
	_expect(walked > 0, "deer walk around")


func _check_fleeing() -> void:
	for kind: int in [DEER, RABBIT]:
		_start()
		var middle := Vector3(0.0, 0.0, 10.0)
		var group := _wildlife.add_group(middle, kind)
		await _wait(1.0)
		_put_player(middle + Vector3(-5.0, 0.0, 8.0), 30.0)
		await _wait(2.0)
		for animal: Animal in group:
			_expect(animal.mood == Animal.Mood.FLEE, "%s runs from a player" % animal.data.id)
		await _wait(18.0)
		for animal: Animal in group:
			var away := animal.position.distance_to(_player[0].place)
			_expect(away > animal.data.safe_distance * 0.8, "%s gets away (%.0f m)" % [animal.data.id, away])

	# The lake is behind them.
	_start()
	_wildlife.add_group(Vector3(20.0, 0.0, -18.0), DEER)
	_put_player(Vector3(8.0, 0.0, -7.0), 30.0)
	await _wait(12.0)


func _check_hunting() -> void:
	_start()
	_put_player(Vector3(0.0, 0.0, 60.0), 20.0)
	var pack := _wildlife.add_group(Vector3(0.0, 0.0, 25.0), WOLF)
	await _wait(12.0)
	_expect(_bites > 0, "wolves bite a player who stands still")
	var bites := _bites
	_put_player(Vector3(0.0, 0.0, 2000.0), 0.0)
	await _wait(8.0)
	_expect(_bites == bites, "nobody bites from far away")
	for wolf: Animal in pack:
		_expect(wolf.mood != Animal.Mood.HUNT, "wolves give up when the player is gone")

	var wolf: Animal = pack[0]
	_put_player(wolf.position + Vector3(6.0, 0.0, 0.0), 0.0)
	wolf.life.hurt(wolf.data.health * 0.8, _player[0])
	await _wait(0.1)
	_expect(wolf.mood == Animal.Mood.FLEE, "a badly hurt wolf runs away")
	wolf.life.hurt(1000.0, _player[0])
	_expect(wolf.is_dead(), "a wolf can die")
	_player.clear()
	await _wait(Animal.GONE_AFTER + 1.0)
	_expect(not is_instance_valid(wolf), "a dead wolf disappears")


func _check_wall() -> void:
	_start()
	var pack := _wildlife.add_group(LAND.WALL + Vector3(12.0, 0.0, 0.0), WOLF)
	_put_player(LAND.WALL + Vector3(-6.0, 0.0, 0.0), 30.0)
	await _wait(14.0)
	_expect(_bites > 0, "wolves find their way around a wall")
	_expect(pack.size() >= 2, "wolves come as a pack")


func _check_pack_and_prey() -> void:
	_start()
	_wildlife.add_group(Vector3(0.0, 0.0, 60.0), WOLF)
	var herd := _wildlife.add_group(Vector3(0.0, 0.0, 25.0), DEER)
	await _wait(6.0)
	var ran := herd.filter(func(deer: Variant) -> bool:
		return not is_instance_valid(deer) or deer.is_dead() or deer.position.distance_to(Vector3(0.0, 0.0, 25.0)) > 20.0)
	_expect(ran.size() == herd.size(), "deer run from wolves")


func _check_spawning() -> void:
	_start()
	_wildlife.around.ground_kind = func(place: Vector3) -> int: return 0 if place.x < 0.0 else 1
	_put_player(Vector3.ZERO, 0.0)
	await _wait(0.1)
	var closest := INF
	for i in 60:
		for animal: Animal in _animals():
			if animal.get_meta(&"seen", false):
				continue
			animal.set_meta(&"seen", true)
			closest = minf(closest, Vector2(animal.position.x, animal.position.z).length())
			if animal.data.id == &"wolf":
				_expect(animal.position.x > -8.0, "wolves only appear on their own ground")
		await _wait(0.5)
	var found := {}
	for animal: Animal in _animals():
		found[animal.data.id] = true
	_expect(found.size() == 3, "all three kinds appear: %s" % [found.keys()])
	_expect(closest > 60.0, "nobody appears right beside the player (%.0f m)" % closest)
	_expect(_animals().size() < 30, "there are not too many (%d)" % _animals().size())
	_wildlife.around.ground_kind = func(_place: Vector3) -> int: return 4
	_wildlife._add_group_for_test(Vector3(0.0, 0.0, 20.0), DEER)
	_put_player(Vector3(5000.0, 0.0, 0.0), 0.0)
	await _wait(2.0)
	_expect(_animals().is_empty(), "they go away when everybody is far")


# --- Helpers ----------------------------------------------------------------------------

## A fresh piece of land without animals or players.
func _start() -> void:
	if _wildlife != null:
		_wildlife.free()
	_player.clear()
	_bites = 0
	_wildlife = WILDLIFE.instantiate()
	add_child(_wildlife)
	_wildlife.around.ground_height = LAND.height
	_wildlife.around.water_height = LAND.water
	_wildlife.players = func() -> Array[SenseTarget]: return _player
	_wildlife.player_bitten.connect(func(_peer_id: int, _damage: float, _from: Vector3) -> void: _bites += 1)


func _put_player(place: Vector3, noise: float) -> void:
	place.y = LAND.height(place)
	_player = [SenseTarget.new(&"player", 1, place, noise)]


func _animals() -> Array[Node]:
	return _wildlife.get_node(^"Animals").get_children()


func _wait(seconds: float) -> void:
	for i in int(seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		for animal: Animal in _animals():
			if animal.is_dead():
				continue
			_deepest = maxf(_deepest, LAND.water(animal.position) - LAND.height(animal.position))
			_off_ground = maxf(_off_ground, absf(animal.position.y - LAND.height(animal.position)))
			var beside := (animal.position - LAND.WALL).abs()
			if beside.x < LAND.WALL_SIZE.x / 2.0 and beside.z < LAND.WALL_SIZE.z / 2.0:
				_through_wall = true


func _expect(passed: bool, what: String) -> void:
	if not passed:
		_problems += 1
		print("FAILED: ", what)
