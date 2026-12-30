extends Node
## The shared event list. Modules never call each other: they emit a signal here
## and any other module can listen. Add a signal only when something uses it.

@warning_ignore_start("unused_signal")

# Requests, sent by menus and by the main scene.
signal quick_play_requested
signal host_requested(port: int)
signal join_requested(address: String, port: int)
signal leave_requested

# Session, sent by the net module.
## The game is about to host or join. Build the level now, so that it exists
## before the first network message arrives.
signal session_starting
signal session_started(is_host: bool)
## The session is over. [param reason] is text for the player, empty when they left.
signal session_ended(reason: String)
signal player_joined(peer_id: int)
signal player_left(peer_id: int)

@warning_ignore_restore("unused_signal")
