extends Node3D
## An empty room where connected players walk around as capsules.
## The host creates and removes the players, and the spawner copies that to everyone.

const PLAYER := preload("res://modules/player/capsule_player.tscn")

@onready var _players: Node3D = $Players
@onready var _spawner: MultiplayerSpawner = $PlayerSpawner
@onready var _spawn_points: Array[Node] = $SpawnPoints.get_children()


func _ready() -> void:
	_spawner.spawn_function = _create_player
	Events.session_started.connect(_on_session_started)
	Events.player_joined.connect(_on_player_joined)
	Events.player_left.connect(_on_player_left)
	TestMenu.add_button(self, "Test room", "Back to start", _move_to_start)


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
	player.transform = _spawn_points[data["slot"]].transform
	return player


func _free_slot() -> int:
	var used := _players.get_children().map(func(player: CapsulePlayer) -> int: return player.slot)
	for slot in _spawn_points.size():
		if slot not in used:
			return slot
	return 0


func _move_to_start() -> void:
	var player: CapsulePlayer = _players.get_node(str(multiplayer.get_unique_id()))
	player.transform = _spawn_points[player.slot].transform
	player.velocity = Vector3.ZERO
