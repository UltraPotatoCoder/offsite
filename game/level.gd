extends Node3D
## The game world: the map, the ruins, the time of day, and everybody who is connected.
## The host creates and removes the players, and the spawner copies that to everyone.

const PLAYER := preload("res://modules/player/capsule_player.tscn")
const BIKE_BAGS := preload("res://modules/inventory/bike_bags.tscn")
const MAP_EDGE := 8150.0
## Below this somebody has fallen off the world.
const LOWEST := -60.0
## How long a player hangs in the air after a jump, while the ground there becomes solid.
const HOLD_SECONDS := 0.5

## Where the test menu can take you: x, z, and the way to look in degrees.
## 0 is north, 90 west, 180 south and 270 east.
const JUMPS: Dictionary[String, Vector3] = {
	"Start hill": Vector3(-96, 486, 95),
	"Fuel station": Vector3(88, 622, 28),
	"House": Vector3(158, 642, 180),
	"Farm": Vector3(362, 476, 315),
	"Roadside wreck": Vector3(-546, 708, 110),
	"Valley": Vector3(1840, 1327, 227),
	"Pine forest": Vector3(-4757, -2475, 258),
	"Desert": Vector3(5034, 2943, 266),
	"Canyon": Vector3(3892, -1631, 288),
	"Wetland": Vector3(-3539, 5229, 44),
	"Snow mountains": Vector3(300, -5607, 290),
	"City": Vector3(-1700, 900, 80),
	"North-west corner": Vector3(-7820, -7820, 225),
	"North-east corner": Vector3(7820, -7820, 135),
	"South-west corner": Vector3(-7820, 7820, 315),
	"South-east corner": Vector3(7820, 7820, 45),
}

var _held_for := 0.0
var _held_at := Vector3.ZERO

@onready var _world: World = $World
@onready var _climate: Climate = $Climate
@onready var _places: Node3D = $Places
@onready var _bike: Motorcycle = $Motorcycle
@onready var _inventories: Inventories = $Inventories
@onready var _map: MapScreen = $MapScreen
@onready var _players: Node3D = $Players
@onready var _spawner: MultiplayerSpawner = $PlayerSpawner
@onready var _spawn_points: Array[Node] = $SpawnPoints.get_children()


func _ready() -> void:
	_spawner.spawn_function = _create_player
	var spot: Transform3D = $BikeSpot.transform
	spot.origin.y = _world.ground_height(spot.origin)
	_bike.place_at(spot)
	var bags: BikeBags = BIKE_BAGS.instantiate()
	_bike.attach(bags)
	_inventories.player_of = _player_of
	_inventories.add_bike(_bike.name, bags, _bike.add_fuel)
	_inventories.days_passed = func() -> float: return _climate.days
	for container: LootContainer in get_tree().get_nodes_in_group(LootContainer.GROUP):
		_inventories.add_storage(str(_places.get_path_to(container)), container.handle, container.bag, container.loot.roll)
	var floors: Array[Dictionary] = []
	for ground: BareGround in get_tree().get_nodes_in_group(BareGround.GROUP):
		floors.append({ "place": ground.global_transform, "size": ground.size })
	_world.keep_grass_out(floors)
	_map.marks = _map_marks
	Motorcycle.water_height = _world.water_height
	CapsulePlayer.water_height = _world.water_height
	Motorcycle.ground_kind = _world.ground_kind
	Events.session_started.connect(_on_session_started)
	Events.player_joined.connect(_on_player_joined)
	Events.player_left.connect(_on_player_left)
	for place in JUMPS:
		TestMenu.add_button(self, "Go to", place, _jump.bind(JUMPS[place]))
	TestMenu.add_button(self, "Graphics", "FSR 2.2 on or off", _switch_fsr)


func _physics_process(delta: float) -> void:
	var player := _own_player()
	# Bikes and falling bodies find their own way back to the ground.
	if player == null or player.is_down or _own_bike() != null:
		_held_for = 0.0
		return
	if _held_for > 0.0 and not player.flying:
		_held_for -= delta
		player.position = _held_at
		player.velocity = Vector3.ZERO
		return
	player.position.x = clampf(player.position.x, -MAP_EDGE, MAP_EDGE)
	player.position.z = clampf(player.position.z, -MAP_EDGE, MAP_EDGE)
	# Nobody can end up under the ground, not even when it was still loading.
	var ground := _world.ground_height(player.position)
	if player.flying:
		player.position.y = maxf(player.position.y, maxf(ground, World.SEA_LEVEL) + 0.5)
	elif player.position.y < maxf(ground - 1.0, LOWEST):
		player.position.y = ground + 0.1
		player.velocity.y = 0.0


func _on_session_started(is_host: bool) -> void:
	if is_host:
		_on_player_joined(1)


func _on_player_joined(peer_id: int) -> void:
	if multiplayer.is_server():
		_spawner.spawn({ "peer_id": peer_id, "slot": _free_slot() })


func _on_player_left(peer_id: int) -> void:
	if multiplayer.is_server() and _players.has_node(str(peer_id)):
		_players.get_node(str(peer_id)).queue_free()


func _create_player(data: Dictionary) -> Node:
	var player: CapsulePlayer = PLAYER.instantiate()
	player.name = str(data["peer_id"])
	player.peer_id = data["peer_id"]
	player.slot = data["slot"]
	var start: Marker3D = _spawn_points[data["slot"]]
	player.transform = start.transform
	player.position.y = _world.ground_height(start.position) + 0.1
	if player.peer_id == multiplayer.get_unique_id():
		_world.set_solid_around(player)
		_hold(player.position)
	return player


func _own_player() -> CapsulePlayer:
	return _player_of(multiplayer.get_unique_id())


func _player_of(peer_id: int) -> CapsulePlayer:
	return _players.get_node_or_null(str(peer_id))


## The bike this player is riding, or null.
func _own_bike() -> Motorcycle:
	for bike: Motorcycle in get_tree().get_nodes_in_group(Motorcycle.GROUP):
		if bike.is_ridden_by_me():
			return bike
	return null


## What the map shows: this player first, and then every bike they are not riding.
func _map_marks() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var ridden := _own_bike()
	var me: Node3D = ridden if ridden != null else _own_player()
	if me == null:
		return found
	found.append({ "name": "You", "place": me.global_position, "facing": -me.global_basis.z })
	for bike: Motorcycle in get_tree().get_nodes_in_group(Motorcycle.GROUP):
		if bike != ridden:
			found.append({ "name": "Bike", "place": bike.global_position, "facing": -bike.global_basis.z })
	return found


func _free_slot() -> int:
	var used := _players.get_children().map(func(player: CapsulePlayer) -> int: return player.slot)
	for slot in _spawn_points.size():
		if slot not in used:
			return slot
	return 0


func _jump(to: Vector3) -> void:
	var player := _own_player()
	# Side by side, so that players who jump to the same place do not land on each other.
	var place := Vector3(to.x, 0.0, to.y) + Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(to.z)) * player.slot * 1.5
	place.y = maxf(_world.ground_height(place), World.SEA_LEVEL if player.flying else -INF) + 0.1
	var bike := _own_bike()
	if bike != null:
		bike.place_at(Transform3D(Basis(Vector3.UP, deg_to_rad(to.z)), place))
		return
	player.is_down = false
	player.look_towards(deg_to_rad(to.z))
	player.position = place
	_hold(place)


func _hold(place: Vector3) -> void:
	_held_at = place
	_held_for = HOLD_SECONDS


## Draws fewer pixels and lets FSR 2.2 fill in the rest. It smooths edges by itself, so
## the normal edge smoothing is off while it runs.
func _switch_fsr() -> void:
	var screen := get_viewport()
	if screen.scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2:
		screen.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		screen.scaling_3d_scale = 1.0
		screen.msaa_3d = ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")
	else:
		screen.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		screen.scaling_3d_scale = 0.67
		screen.msaa_3d = Viewport.MSAA_DISABLED
