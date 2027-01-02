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

# Riding, sent on every PC: rider_stood by the player module, the rest by the motorcycle module.
## A player got on and sits at [param seat]. [param holds] is where the left hand, right
## hand, left foot and right foot go.
signal ride_started(peer_id: int, seat: Node3D, holds: Array[Node3D])
## A player stood up on the pegs, or sat down again.
signal rider_stood(peer_id: int, standing: bool)
## A player got off, and stands at [param exit].
signal ride_ended(peer_id: int, exit: Transform3D)
## Sent by a player who just appeared. Every ridden bike answers with ride_started.
signal riders_requested
## A crash threw the rider off. Sent only on the rider's PC, just before ride_ended.
## [param impact] is how fast they hit something, in m/s.
signal rider_thrown(peer_id: int, speed: Vector3, impact: float)
## Sent every frame for each wheel that touches the ground at [param place]. [param up]
## points away from the ground, and [param slip] goes from 0 when rolling to 1 when sliding.
## [param leader] is the wheel that this one follows, null for a front wheel.
signal wheel_rolled(wheel: Node3D, place: Vector3, up: Vector3, speed: Vector3, slip: float, leader: Node3D)

# Health, sent by the player module about the player on this PC.
signal health_changed(health: float, max_health: float)
## Food and water go from 0 to 100.
signal needs_changed(food: float, water: float, is_sick: bool)
## Sent once when the health is gone. The level wakes the player up somewhere else.
signal player_died(peer_id: int)

# For the player on this PC, sent by any module.
## A short message to show on the screen.
signal player_told(text: String)
## The player wants the game saved now. Only the host has something to save.
signal save_requested

@warning_ignore_restore("unused_signal")
