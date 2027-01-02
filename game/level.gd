extends Node3D
## The game world: the map, the ruins, the time of day, and everybody who is connected.
## The host creates and removes the players, and the spawner copies that to everyone.
## It also decides what sleeping and dying do, and when the game is saved.

const PLAYER := preload("res://modules/player/capsule_player.tscn")
const BIKE_BAGS := preload("res://modules/inventory/bike_bags.tscn")
const MAP_EDGE := 8150.0
## Below this somebody has fallen off the world.
const LOWEST := -60.0
## How long a player hangs in the air after a jump, while the ground there becomes solid.
const HOLD_SECONDS := 0.5
const SAVE_EVERY := 60.0

## What somebody new has in their backpack.
const KIT: Dictionary[StringName, int] = { &"canned_food": 3, &"water_bottle": 1 }
## What a new world has on the bike, and how full its tank is, from 0 to 1.
const KIT_ON_BIKE := &"small_tent"
const KIT_FUEL := 0.5

## Sleeping lasts until this hour. By day, or when that is too soon or too far away, it lasts
## a fixed time.
const WAKE_HOUR := 7.0
const NIGHT_HOURS := Vector2(3.0, 13.0)
const NAP_HOURS := 8.0
## How long the screen stays dark after going to sleep, and after dying.
const SLEEP_SECONDS := 2.5
const DEAD_SECONDS := 4.0
## How long you still see the body before that.
const FALL_SECONDS := 1.5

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
## Where the player on this PC wakes up after dying: at the last tent they pitched or slept
## in, or else where they started.
var _wake_up_at := Transform3D.IDENTITY
## Where the floors of the buildings are.
var _floors: Array[Dictionary] = []
## Only on the host, and not in the checks.
var _keeps_save := false
var _since_saved := 0.0

@onready var _world: World = $World
@onready var _climate: Climate = $Climate
@onready var _places: Node3D = $Places
@onready var _bike: Motorcycle = $Motorcycle
@onready var _inventories: Inventories = $Inventories
@onready var _placed: PlacedThings = $PlacedThings
@onready var _map: MapScreen = $MapScreen
@onready var _fade: FadeScreen = $FadeScreen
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
	_inventories.refusal = func(item: ItemData) -> String: return _own_player().refusal(item)
	_inventories.used.connect(func(item: ItemData) -> void: _own_player().use(item))
	_inventories.placing_asked.connect(_start_placing)
	for container: LootContainer in get_tree().get_nodes_in_group(LootContainer.GROUP):
		_inventories.add_storage(str(_places.get_path_to(container)), container.handle, container.bag, container.loot.roll)
	_placed.player_of = _player_of
	_placed.take_item = _inventories.take_to_place
	_placed.pack_item = _inventories.pack_up
	_placed.water_height = _world.water_height
	_placed.changed.connect(_keep_grass_out)
	_placed.put_down.connect(_on_put_down)
	_placed.slept_in.connect(_sleep)
	for ground: BareGround in get_tree().get_nodes_in_group(BareGround.GROUP):
		_floors.append({ "place": ground.global_transform, "size": ground.size })
	_keep_grass_out()
	_map.marks = _map_marks
	Motorcycle.water_height = _world.water_height
	CapsulePlayer.water_height = _world.water_height
	CapsulePlayer.sea_level = World.SEA_LEVEL
	Motorcycle.ground_kind = _world.ground_kind
	Events.session_started.connect(_on_session_started)
	Events.player_joined.connect(_on_player_joined)
	Events.player_left.connect(_on_player_left)
	Events.player_died.connect(_on_player_died)
	Events.save_requested.connect(_on_save_requested)
	for place in JUMPS:
		TestMenu.add_button(self, "Go to", place, _jump.bind(JUMPS[place]))
	TestMenu.add_button(self, "Graphics", "FSR 2.2 on or off", _switch_fsr)


## Closing the window.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func _process(delta: float) -> void:
	_since_saved += delta
	if _since_saved > SAVE_EVERY:
		save_game()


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
		_open_world()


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
		_wake_up_at = player.transform
		player.wants_to_fill_bottles.connect(_inventories.fill_bottles)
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


## What the map shows: this player first, and then every bike they are not riding, the
## backpacks of players who died, and what is put down.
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
	for place in _inventories.pack_places():
		found.append({ "name": "Backpack", "place": place, "facing": Vector3.FORWARD })
	for thing in _placed.things():
		found.append({ "name": Items.get_item(thing.item).display_name, "place": thing.global_position, "facing": Vector3.FORWARD })
	return found


## Nothing grows inside the buildings, or in and right around what players put down.
func _keep_grass_out() -> void:
	var floors := _floors.duplicate()
	for thing in _placed.things():
		floors.append({ "place": thing.global_transform, "size": Vector2(thing.size.x, thing.size.z) + Vector2.ONE })
	_world.keep_grass_out(floors)


func _free_slot() -> int:
	var used := _players.get_children().map(func(player: CapsulePlayer) -> int: return player.slot)
	for slot in _spawn_points.size():
		if slot not in used:
			return slot
	return 0


func _jump(to: Vector3) -> void:
	var player := _own_player()
	if player.is_dead:
		return
	# Side by side, so that players who jump to the same place do not land on each other.
	var place := Vector3(to.x, 0.0, to.y) + Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(to.z)) * player.slot * 1.5
	place.y = maxf(_world.ground_height(place), World.SEA_LEVEL if player.flying else -INF) + 0.1
	var bike := _own_bike()
	if bike != null:
		bike.place_at(Transform3D(Basis(Vector3.UP, deg_to_rad(to.z)), place))
		return
	player.is_down = false
	_move_player(Transform3D(Basis(Vector3.UP, deg_to_rad(to.z)), place))


## Puts the player on this PC somewhere else, on their feet and never below the ground.
func _move_player(to: Transform3D, hold_seconds := HOLD_SECONDS) -> void:
	var player := _own_player()
	player.look_towards(to.basis.get_euler().y)
	player.position = to.origin
	player.position.y = maxf(to.origin.y, _world.ground_height(to.origin) + 0.1)
	_hold(player.position, hold_seconds)


func _hold(place: Vector3, seconds := HOLD_SECONDS) -> void:
	_held_at = place
	_held_for = seconds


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


# --- Putting things down, sleeping and dying ----------------------------------------

func _start_placing(item: StringName) -> void:
	if _own_bike() == null:
		_placed.start_placing(item)
	else:
		Events.player_told.emit("Get off the bike first")


func _on_put_down(thing: PlacedThing) -> void:
	if thing.is_bed():
		_wake_up_at = thing.wake_up_place()


func _sleep(bed: PlacedThing) -> void:
	var player := _own_player()
	if player.is_dead or _fade.is_covering():
		return
	if player.needs.food <= 0.0 or player.needs.water <= 0.0:
		Events.player_told.emit("You can't sleep on an empty stomach. Eat and drink first")
		return
	_wake_up_at = bed.wake_up_place()
	var hours := fposmod(WAKE_HOUR - _climate.hour, 24.0)
	if hours < NIGHT_HOURS.x or hours > NIGHT_HOURS.y:
		hours = NAP_HOURS
	var wakes := fposmod(_climate.hour + hours, 24.0)
	_fade.cover("You sleep until %d:%02d" % [int(wakes), int(fmod(wakes, 1.0) * 60.0)], SLEEP_SECONDS, func() -> void:
		player.sleep(hours * Climate.DAY_MINUTES * 60.0 / 24.0)
		_move_player(_wake_up_at, SLEEP_SECONDS)
		_ask_to_sleep.rpc_id(1, hours))


## The clock is the same for everybody, so it moves on for the others too.
@rpc("any_peer", "call_local", "reliable")
func _ask_to_sleep(hours: float) -> void:
	if multiplayer.is_server():
		_climate.pass_hours(clampf(hours, 0.0, NIGHT_HOURS.y))
		save_game()


## The player on this PC died. They leave their backpack there and wake up somewhere else.
func _on_player_died(_peer_id: int) -> void:
	var text := "You died"
	if not _inventories.is_empty(_inventories.my_holder()):
		text += "\nYour backpack is still there. The map shows where"
		_inventories.drop_backpack(_spot_below(_own_player().global_position))
	_fade.cover(text, DEAD_SECONDS, func() -> void:
		_own_player().wake_up()
		_move_player(_wake_up_at, DEAD_SECONDS)
		save_game(), FALL_SECONDS)


## Where something lands that falls from here. A backpack floats.
func _spot_below(place: Vector3) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(place + Vector3.UP * 0.5, place + Vector3.DOWN * 100.0, 1))
	var spot: Vector3 = hit.get("position", Vector3(place.x, _world.ground_height(place), place.z))
	spot.y = maxf(spot.y, _world.water_height(spot) - 0.25)
	return spot


# --- Saving -------------------------------------------------------------------------
# Every module keeps its own part of the world, through SaveGame. The players are here,
# because what belongs to one player comes from several modules.

## Continues the save, or starts a new world when there is none. Only on the host.
func _open_world() -> void:
	_keeps_save = not SaveGame.slot.is_empty()
	var error := SaveGame.load_slot(SaveGame.slot) if _keeps_save else ERR_FILE_NOT_FOUND
	if error == OK:
		_player_from_values(1, SaveGame.load_player(SaveGame.slot, SaveGame.my_id()))
		return
	if error != ERR_FILE_NOT_FOUND:
		SaveGame.put_aside(SaveGame.slot)
		Events.player_told.emit("Your world could not be read. It was put aside, and this is a new one")
	_player_from_values(1, {})
	_inventories.put_on_bike(_bike.name, KIT_ON_BIKE)
	_bike.add_fuel(_bike.data.tank_size * KIT_FUEL - _bike.fuel)
	save_game()


## Does nothing when this PC has no save to write. Returns whether the game is saved now.
func save_game() -> bool:
	_since_saved = 0.0
	if not _keeps_save or _own_player() == null:
		return false
	var error := SaveGame.save(SaveGame.slot)
	if error == OK:
		error = SaveGame.save_player(SaveGame.slot, SaveGame.my_id(), _player_to_values(1))
	if error != OK:
		Events.player_told.emit("The game could not be saved: %s" % error_string(error))
	return error == OK


func _on_save_requested() -> void:
	if save_game():
		Events.player_told.emit("Saved")


func _player_to_values(peer_id: int) -> Dictionary:
	var player := _player_of(peer_id)
	var place := Transform3D(Basis(Vector3.UP, player.global_basis.get_euler().y), player.global_position)
	var bike := _own_bike()
	if bike != null:
		# Nobody is on a bike after loading, so they stand beside it.
		place.origin = bike.global_position - bike.global_basis.x
	elif player.flying:
		place.origin.y = _world.ground_height(place.origin)
	return {
		"body": player.to_values(),
		"backpack": _inventories.backpack_to_values(peer_id),
		"place": place,
		"wake_up_at": _wake_up_at,
	}


## [param values] is empty for somebody who is new in this world.
func _player_from_values(peer_id: int, values: Dictionary) -> void:
	if values.is_empty():
		for item in KIT:
			_inventories.give(peer_id, item, KIT[item])
		return
	var player := _player_of(peer_id)
	_inventories.backpack_from_values(peer_id, values["backpack"])
	player.from_values(values["body"])
	_wake_up_at = values["wake_up_at"]
	if player.health > 0.0:
		_move_player(values["place"])
	else:
		# The game was closed between dying and waking up.
		player.wake_up()
		_move_player(_wake_up_at)
