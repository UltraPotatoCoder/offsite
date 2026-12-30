extends Node
## Hosting, joining and leaving. Everything else learns about it through Events.
## Uses Godot's built-in ENet. Step 16 replaces the two peers made here with Steam.

const DEFAULT_PORT := 24565
const MAX_PLAYERS := 4
const JOIN_TIMEOUT_SECONDS := 10.0

var _timeout := Timer.new()


func _ready() -> void:
	_timeout.one_shot = true
	_timeout.timeout.connect(_on_join_failed)
	add_child(_timeout)

	Events.host_requested.connect(host)
	Events.join_requested.connect(join)
	Events.quick_play_requested.connect(quick_play)
	Events.leave_requested.connect(_end.bind(""))

	multiplayer.peer_connected.connect(func(id: int) -> void: Events.player_joined.emit(id))
	multiplayer.peer_disconnected.connect(func(id: int) -> void: Events.player_left.emit(id))
	multiplayer.connected_to_server.connect(_on_joined)
	multiplayer.connection_failed.connect(_on_join_failed)
	multiplayer.server_disconnected.connect(_end.bind("The host closed the game."))


func host(port := DEFAULT_PORT) -> void:
	if is_online():
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, MAX_PLAYERS - 1) != OK:
		_end("Could not host. Port %d is already in use on this PC." % port)
		return
	_start_hosting(peer)


func join(address: String, port := DEFAULT_PORT) -> void:
	if is_online():
		return
	Events.session_starting.emit()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, port) != OK:
		_end("%s is not a valid address." % address)
		return
	multiplayer.multiplayer_peer = peer
	_timeout.start(JOIN_TIMEOUT_SECONDS)


## Starts playing without a menu: the first window on this PC hosts, and any further
## window finds the port taken and joins the first one.
func quick_play() -> void:
	# A plain test socket, because a failed ENet server logs an error.
	var probe := PacketPeerUDP.new()
	var port_is_free := probe.bind(DEFAULT_PORT) == OK
	probe.close()
	if port_is_free:
		host()
	else:
		join("127.0.0.1")


## True while hosting, joined, or trying to join.
func is_online() -> bool:
	return multiplayer.multiplayer_peer is not OfflineMultiplayerPeer


## This PC's addresses on the home network, for the other player to type in.
func local_addresses() -> PackedStringArray:
	var found := PackedStringArray()
	for address in IP.get_local_addresses():
		var parts := address.split(".")
		if parts.size() != 4:
			continue
		var second := parts[1].to_int()
		if (
				parts[0] == "10"
				or (parts[0] == "192" and second == 168)
				or (parts[0] == "172" and second >= 16 and second <= 31)
		):
			found.append(address)
	return found


func _start_hosting(peer: ENetMultiplayerPeer) -> void:
	Events.session_starting.emit()
	multiplayer.multiplayer_peer = peer
	Events.session_started.emit(true)


func _on_joined() -> void:
	_timeout.stop()
	Events.session_started.emit(false)


func _on_join_failed() -> void:
	_end("Could not join. Check the address, or the game may be full.")


func _end(reason: String) -> void:
	_timeout.stop()
	if is_online():
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	Events.session_ended.emit(reason)
