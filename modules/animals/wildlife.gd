class_name Wildlife
extends Node3D
## All the animals. Put wildlife.tscn in a level, and give it the land and the players.
## The host makes the animals, and the spawner copies them to everyone.

const ANIMAL := preload("res://modules/animals/animal.tscn")

## An animal bit a player. Only on the host. [param from] is where the animal stands.
signal player_bitten(peer_id: int, damage: float, from: Vector3)

@export var kinds: Array[AnimalData] = []

## The land. Set its functions before the first animal appears.
var around := Surroundings.new()
## Returns an Array[SenseTarget] with every player. Only needed on the host.
var players := Callable()

## Everybody who can be noticed, worked out at most once per physics frame.
var _targets: Array[SenseTarget] = []
var _targets_from := -1

@onready var _spawner: MultiplayerSpawner = $Spawner
@onready var _animals: Node3D = $Animals
@onready var _areas: AreaSpawner = $Areas


func _ready() -> void:
	around.space = get_world_3d()
	_spawner.spawn_function = _create
	_areas.centres = _player_places
	for kind in kinds.size():
		var data := kinds[kind]
		_areas.add(data.groups_near, data.appears_from, 60.0, 300.0, _suits.bind(data), add_group.bind(kind))
		TestMenu.add_button(self, "Animals", "Bring %s" % data.display_name.to_lower(), _bring.bind(kind))


## Adds a group of animals. [param kind] is its place in [member kinds]. Only on the host.
func add_group(place: Vector3, kind: int) -> Array[Node3D]:
	var data := kinds[kind]
	var herd := Herd.new()
	herd.home = place
	for i in randi_range(data.group_size.x, data.group_size.y):
		var beside := place + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(1.0, 3.0 + i)
		beside.y = around.height(beside)
		var animal: Animal = _spawner.spawn({ "kind": kind, "place": beside, "turn": randf() * TAU, "antlers": i == 0 })
		# It is in the tree by now, but it starts to think in the next physics frame.
		animal.targets = _everybody
		animal.bit.connect(_on_bit.bind(animal))
		animal.join(herd)
	return herd.members.duplicate()


## Runs on every PC.
func _create(from: Dictionary) -> Node:
	var animal: Animal = ANIMAL.instantiate()
	animal.data = kinds[from["kind"]]
	animal.around = around
	animal.antlers = from["antlers"] and animal.data.shape.has_antlers
	animal.position = from["place"]
	animal.rotation.y = from["turn"]
	return animal


func _suits(place: Vector3, data: AnimalData) -> bool:
	place.y = around.height(place)
	return around.kind(place) in data.grounds and around.depth(place) < 0.0 \
			and around.slope(place, place + Vector3(3.0, 0.0, 0.0)) < data.steepest * 0.6 \
			and around.slope(place, place + Vector3(0.0, 0.0, 3.0)) < data.steepest * 0.6 \
			and around.is_open(place)


func _everybody() -> Array[SenseTarget]:
	if _targets_from != Engine.get_physics_frames():
		_targets_from = Engine.get_physics_frames()
		_targets = _all_players()
		for animal: Animal in _animals.get_children():
			if not animal.is_dead():
				_targets.append(animal.as_target())
	return _targets


func _all_players() -> Array[SenseTarget]:
	var found: Array[SenseTarget] = []
	if players.is_valid():
		found.assign(players.call())
	return found


func _player_places() -> Array[Vector3]:
	var places: Array[Vector3] = []
	for player in _all_players():
		places.append(player.place)
	return places


func _on_bit(prey: SenseTarget, damage: float, by: Animal) -> void:
	if prey.kind == &"player":
		player_bitten.emit(prey.id, damage, by.global_position)
		return
	var animal := instance_from_id(prey.id) as Animal
	if animal != null:
		animal.life.hurt(damage, by.as_target())


## For the test menu: a group about 25 m in front of the camera.
func _bring(kind: int) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var ahead := -camera.global_basis.z
	ahead.y = 0.0
	_add_group_for_test.rpc_id(1, camera.global_position + ahead.normalized() * 25.0, kind)


@rpc("any_peer", "call_local", "reliable")
func _add_group_for_test(place: Vector3, kind: int) -> void:
	if OS.is_debug_build() and kind >= 0 and kind < kinds.size():
		_areas.add_once(add_group(place, kind))
