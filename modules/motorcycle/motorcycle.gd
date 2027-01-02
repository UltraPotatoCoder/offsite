class_name Motorcycle
extends CharacterBody3D
## A motorcycle anyone can get on. Drop motorcycle.tscn into a level and it rides.
##
## The rider's PC moves the bike and sends the result to the others. The host only
## decides who is riding. A parked bike does not move, so it needs no ground around it.
##
## The bike's origin is on the ground, halfway between the wheels, and it faces -Z.

const GROUP := &"motorcycles"
const GROUND_LAYER := 1
## Getting off is only possible below this speed, in m/s.
const GET_OFF_SPEED := 4.0
const STEERING_SPEED := 6.0
## Seconds between two updates to the other players.
const SEND_RIDDEN := 0.03
const SEND_PARKED := 0.2
const MAX_PITCH := 1.15
const MAX_LEAN := 0.95
## How high the weight sits, which makes the nose dive when braking.
const WEIGHT_HEIGHT := 0.4
## The most the back slides out with Space, in radians.
const MAX_SLIDE := 0.75
## How much of the side grip is left in a full slide.
const SLIDE_GRIP := 0.45
## Sliding at this angle counts as a full slide, for dust and tracks.
const FULL_SLIDE := 0.55
## Holding the brake this long after stopping rolls the bike back.
const REVERSE_AFTER_SECONDS := 0.35
## In water too deep to ride, the bike goes back to the bank after this long.
const SINK_SECONDS := 1.0
const LYING_LEAN := 1.2
## The kinds of ground where the tail wobbles, as [member ground_kind] numbers them.
const SAND := 4
const SNOW := 7
## Seconds for the rider to go from sitting to standing.
const STAND_UP_SECONDS := 0.35
const MAX_BAR_ANGLE := 0.5
## Kerbs higher than this stop the bike instead of lifting the wheel.
const MAX_KERB := 0.45
const LOST_AFTER_SECONDS := 6.0
## Squared distance of the bike's weight from its middle, which sets how fast it pitches.
const PITCH_INERTIA := 0.36
## In the air W lifts the nose this far above the way the bike flies, and S drops it.
const NOSE_UP := 0.12
const NOSE_DOWN := 0.35
## How fast A and D turn the bike in the air, in radians per second.
const AIR_TURN := 0.5
## Legs take part of a landing, so standing allows this much harder ones.
const STANDING_LANDING := 1.3
## A hit from this part of a crash on shakes the bike, which costs grip for a moment.
const SHAKE_FROM := 0.45
const SHAKE_SECONDS := 0.7
## Out of fuel, the rider pushes the bike along with their feet, up to this speed.
const FEET_SPEED := 1.5
const FEET_PUSH := 3.0

## Tells how high the water surface is at a position. The level sets it, and without it
## there is no water.
static var water_height := Callable()
## Tells which kind of ground is at a position, as a number. The level sets this one too.
static var ground_kind := Callable()

@export var data: BikeData

## Peer id of the rider, 0 when parked. Decided by the host.
@export var rider_id := 0:
	set(value):
		if value != rider_id:
			var before := rider_id
			rider_id = value
			if is_node_ready():
				_on_rider_changed(before)

# What the rider's PC sends to the others, or the host for a parked bike.
var net_position := Vector3.ZERO
## Pitch, yaw, steering, lean.
var net_pose := Vector4.ZERO
var net_velocity := Vector3.ZERO
## How far the front and rear wheel are pushed up.
var net_wheels := Vector2.ZERO

var steering := 0.0
var lean := 0.0
## Litres in the tank, the same on every PC. Change it with [method add_fuel].
var fuel := 0.0

var _yaw := 0.0
var _pitch := 0.0
var _pitch_speed := 0.0
var _needs_ground := true
var _seconds_in_air := 0.0
var _last_safe := Transform3D.IDENTITY
var _previous := Transform3D.IDENTITY
var _front: Wheel
var _rear: Wheel
## Set between a crash and the host taking the bike back.
var _crashed := false
var _landing_hit := 0.0
## How much the last hit still shakes the bike, from 0 to 1.
var _shaken := 0.0
## What the ground under the wheels does, as [GroundGrip] describes it. It changes smoothly.
var _ground := GroundGrip.DIRT
var _send_in := 0.0
## The sideways push of the corner, compared with gravity, and how fast it changes.
var _corner := 0.0
var _corner_speed := 0.0
var _brake := 0.0
## The rider stands on the pegs, and how far up they are, from 0 to 1.
var _rider_stands := false
var _standing := 0.0
## How hard the rear tyre has been pushed in a corner, from -1 to 1, and how far the rear
## brake has thrown the back out, from 0 to 1. Both build up and fade over time.
var _load := 0.0
var _skid := 0.0
## How far the back is out, in radians: from slipping in a corner, and from the rear brake.
## Positive points the nose to the right.
var _slip := 0.0
var _slide := 0.0
## How far the back wheel and the tail are turned by the wobble, in radians, and how strong
## it is, from 0 to 1. Only the model moves, and every PC works it out for itself.
var _wobble := 0.0
var _wobble_size := 0.0
var _wobble_time := 0.0
## The speed that belongs to where the bike is drawn, which follows a little late on other PCs.
var _seen_velocity := Vector3.ZERO
var _seconds_stopped := 0.0
var _seconds_sunk := 0.0
## How deep the front and rear wheel stand in water.
var _front_depth := 0.0
var _rear_depth := 0.0
var _last_dry := Transform3D.IDENTITY
## How fast the bike is gaining speed, smoothed. Negative when braking.
var _gain := 0.0
var _speed_before := 0.0
## Left hand, right hand, left foot, right foot.
var _holds: Array[Node3D] = []

@onready var _visual: Node3D = $Visual
@onready var _model: Node3D = $Visual/Model
@onready var _bars: Node3D = _part("Steering")
@onready var _bars_rest := _bars.basis
@onready var _tail: Node3D = _part("Tail")
@onready var _tail_rest := _tail.transform
@onready var _seat: Node3D = $Visual/Seat
@onready var _reach: Interactable = $Reach
@onready var _prompt: Label3D = $Prompt
## The dash on the player's screen, and the one on the bike itself.
@onready var _dash: BikeDash = $Dash
@onready var _screen: BikeScreen = $Screen


class Wheel:
	var hub: Vector3
	## The node that moves with the suspension, and the one that spins.
	var arm: Node3D
	var arm_rest: Transform3D
	var tyre: Node3D
	var push := 0.0
	var touches := false
	var normal := Vector3.UP
	## The slip that dust and tracks see, from 0 to 1.
	var slip := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_front = _make_wheel("ForkLower", "FrontWheel")
	_rear = _make_wheel("Swingarm", "RearWheel")
	_seat.position = data.seat_position
	_screen.reparent(_part("Dashboard"), false)
	fuel = data.tank_size
	for hold: Array in [[_bars, data.grip_position], [_visual, data.peg_position]]:
		for side: float in [-1.0, 1.0]:
			var marker := Marker3D.new()
			hold[0].add_child(marker)
			marker.global_position = _visual.to_global(hold[1] * Vector3(side, 1.0, 1.0))
			_holds.append(marker)

	# Drawn between physics steps, so it stays smooth on any monitor.
	_visual.top_level = true
	_set_place(global_transform)

	_reach.used.connect(func(_peer_id: int) -> void: ask_to_ride())
	Events.riders_requested.connect(_announce_rider)
	Events.player_left.connect(_on_player_left)
	Events.rider_stood.connect(_on_rider_stood)
	Events.player_died.connect(_on_player_died)
	SaveGame.register_section(_section(), _to_values, _from_values)
	if get_tree().get_first_node_in_group(GROUP) == self:
		TestMenu.add_button(self, "Motorcycle", "Bring a bike to me", _bring_nearest)
		TestMenu.add_button(self, "Motorcycle", "Fill the tank", _fill_nearest.bind(1.0))
		TestMenu.add_button(self, "Motorcycle", "Leave 2% in the tank", _fill_nearest.bind(0.02))
	_on_rider_changed(0)


func _exit_tree() -> void:
	SaveGame.unregister_section(_section())


func is_ridden_by_me() -> bool:
	return rider_id != 0 and rider_id == multiplayer.get_unique_id()


## Forward speed in m/s, negative when rolling back. Works on every PC.
func get_speed() -> float:
	return (velocity if _is_mine() else net_velocity).dot(-global_basis.z)


func is_on_ground() -> bool:
	return _front.touches or _rear.touches


## Moves the bike, for example to jump to another biome. Call it on the rider's PC,
## or on the host when it is parked. It waits in place until there is ground below.
func place_at(place: Transform3D) -> void:
	_set_place(place)


## Puts something on the bike, such as luggage, that leans and rides along with it. Its
## origin is on the ground between the wheels, like the bike's own.
func attach(thing: Node3D) -> void:
	_visual.add_child(thing)


## Puts fuel in the tank, or takes it out when [param litres] is negative. Call it on any
## PC, on one only. Returns how much went in, which is less when the tank is full.
func add_fuel(litres: float) -> float:
	var fits := clampf(litres, -fuel, data.tank_size - fuel)
	# Shown here right away, but the PC that moves the bike has the last word.
	fuel += fits
	if not _is_mine():
		_change_fuel.rpc_id(rider_id if rider_id != 0 else 1, fits)
	return fits


## Moves the bike one physics step. [param throttle] and [param steer] go from -1 to 1,
## where a negative throttle brakes and then rolls back.
func drive(throttle: float, steer: float, skid: bool, delta: float) -> void:
	_previous = global_transform
	if _crashed:
		return
	if _needs_ground:
		_needs_ground = not _put_on_ground()
		_send()
		return

	_landing_hit = 0.0
	var gravity := get_gravity().length()
	velocity += get_gravity() * delta
	_touch_ground(_front, gravity, delta)
	_touch_ground(_rear, gravity, delta)
	steering = move_toward(steering, steer, STEERING_SPEED * delta)
	_standing = move_toward(_standing, float(_rider_stands), delta / STAND_UP_SECONDS)
	_skid = move_toward(_skid, float(skid), delta / (data.slip_build if skid else data.slip_fade))
	_front_depth = _depth_at(_front)
	_rear_depth = _depth_at(_rear)
	_shaken = move_toward(_shaken, 0.0, delta / SHAKE_SECONDS)
	_burn_fuel(throttle, delta)

	if is_on_ground():
		_feel_ground(delta)
		var normal := (_front.normal + _rear.normal).normalized()
		var weight := gravity * maxf(normal.y, 0.0)
		_push_along(throttle, skid, weight, delta)
		_turn(throttle, gravity, weight, delta)
	else:
		_swing_tail(0.0, delta)
		_corner_towards(0.0, delta)
		_lean_towards(steering * 0.35, delta)
		_yaw -= steering * AIR_TURN * delta
		# The nose slowly follows the direction of travel, and the rider can tip it.
		var flat := Vector2(velocity.x, velocity.z).length()
		var target := clampf(atan2(velocity.y, maxf(flat, 5.0)), -0.5, 0.5)
		target += throttle * (NOSE_UP if throttle > 0.0 else NOSE_DOWN)
		_pitch_speed = lerpf(_pitch_speed, (target - _pitch) * 2.5, 1.0 - exp(-6.0 * delta))
	_wade(delta)

	_pitch = clampf(_pitch + _pitch_speed * delta, -MAX_PITCH, MAX_PITCH)
	if absf(_pitch) == MAX_PITCH:
		_pitch_speed = 0.0
	_apply_rotation()
	var before := velocity
	move_and_slide()
	# This movement mode stops at walls but leaves the speed as it was.
	for i in get_slide_collision_count():
		var normal := get_slide_collision(i).get_normal()
		velocity -= normal * minf(velocity.dot(normal), 0.0)
	var hit := before - velocity
	# How close each of them came to a crash, which is at 1.
	var hit_part := hit.length() / data.crash_speed
	var landing_part := _landing_hit / (data.landing_speed * lerpf(1.0, STANDING_LANDING, _standing))
	if maxf(hit_part, landing_part) > 1.0:
		_crash(before, maxf(hit.length(), _landing_hit))
		return
	_shake(hit_part, landing_part, hit.normalized())
	_come_back_when_lost(delta)
	_come_back_when_sunk(delta)
	_send()


func _physics_process(delta: float) -> void:
	if is_ridden_by_me():
		var steer := 0.0
		var throttle := 0.0
		var skid := false
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			steer = Input.get_axis("move_left", "move_right")
			throttle = Input.get_axis("move_back", "move_forward")
			skid = Input.is_action_pressed("jump")
		drive(throttle, steer, skid, delta)
	elif _is_mine() and _needs_ground:
		_needs_ground = not _put_on_ground()
		_previous = global_transform
		_send()


func _process(delta: float) -> void:
	if _is_mine():
		_share(delta)
		var part := Engine.get_physics_interpolation_fraction() if is_ridden_by_me() else 1.0
		_visual.global_transform = _previous.interpolate_with(global_transform, part)
		_seen_velocity = velocity
	else:
		var follow := 1.0 - exp(-14.0 * delta)
		if position.distance_squared_to(net_position) > 100.0:
			follow = 1.0
		position = position.lerp(net_position + net_velocity * 0.05, follow)
		_pitch = lerp_angle(_pitch, net_pose.x, follow)
		_yaw = lerp_angle(_yaw, net_pose.y, follow)
		steering = lerpf(steering, net_pose.z, follow)
		lean = lerpf(lean, net_pose.w, follow)
		_seen_velocity = _seen_velocity.lerp(net_velocity, follow)
		_front.push = lerpf(_front.push, net_wheels.x, follow)
		_rear.push = lerpf(_rear.push, net_wheels.y, follow)
		_apply_rotation()
		_visual.global_transform = global_transform
	_report_wheels(delta)
	_wobble_tail(delta)
	_visual.rotate_object_local(Vector3.BACK, -lean)
	_move_parts(delta)
	var too_deep := _front_depth > data.wading_depth
	_prompt.text = "Too deep" if too_deep else "Out of fuel"
	_prompt.visible = is_ridden_by_me() and (too_deep or fuel <= 0.0)
	_dash.visible = is_ridden_by_me()
	if _dash.visible:
		_dash.show_ride(get_speed(), fuel / data.tank_size)
	_screen.show_ride(get_speed(), fuel / data.tank_size)


## Getting on goes through the Interactable, and this is for getting off.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and is_ridden_by_me():
		if is_on_ground() and velocity.length() < GET_OFF_SPEED:
			get_viewport().set_input_as_handled()
			_ask_to_get_off.rpc_id(1, net_position, net_pose, fuel)


## Asks the host for the bike. rider_id changes when it says yes.
func ask_to_ride() -> void:
	_ask_to_ride.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func _ask_to_ride() -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	var riding := get_tree().get_nodes_in_group(GROUP).any(
			func(bike: Motorcycle) -> bool: return bike.rider_id == peer_id)
	if multiplayer.is_server() and rider_id == 0 and not riding:
		rider_id = peer_id


@rpc("any_peer", "call_local", "reliable")
func _ask_to_get_off(last_position: Vector3, last_pose: Vector4, last_fuel: float) -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != rider_id:
		return
	net_position = last_position
	net_pose = last_pose
	fuel = clampf(last_fuel, 0.0, data.tank_size)
	rider_id = 0


@rpc("any_peer", "call_remote", "reliable")
func _change_fuel(litres: float) -> void:
	if _is_mine():
		fuel = clampf(fuel + litres, 0.0, data.tank_size)
	else:
		# Somebody got on or off at the same moment, so pass it on.
		_change_fuel.rpc_id(rider_id if rider_id != 0 else 1, litres)


@rpc("any_peer", "call_local", "reliable")
func _ask_to_move(place: Transform3D) -> void:
	if multiplayer.is_server() and rider_id == 0 and OS.is_debug_build():
		_set_place(place)


func _share(delta: float) -> void:
	_send_in -= delta
	if _send_in <= 0.0:
		_send_in = SEND_PARKED if rider_id == 0 else SEND_RIDDEN
		_receive_state.rpc(net_position, net_pose, net_velocity, net_wheels, fuel)


## A message and not a MultiplayerSynchronizer, because the sender changes when someone
## gets on or off. Updates from the previous one can still be on their way then. They are
## normal and are dropped here, where a synchronizer reports each one as an error.
@rpc("any_peer", "call_remote", "unreliable_ordered")
func _receive_state(
		place: Vector3, pose: Vector4, speed: Vector3, wheels: Vector2, litres: float) -> void:
	var sender := rider_id if rider_id != 0 else 1
	if multiplayer.get_remote_sender_id() != sender or _is_mine():
		return
	net_position = place
	net_pose = pose
	net_velocity = speed
	net_wheels = wheels
	fuel = litres


func _on_player_left(peer_id: int) -> void:
	if multiplayer.is_server() and rider_id == peer_id:
		rider_id = 0


## Nobody holds on any more, so the bike falls over as in a crash, without the hit.
func _on_player_died(peer_id: int) -> void:
	if peer_id == rider_id and is_ridden_by_me() and not _crashed:
		_crash(velocity, 0.0)


## The PC that decides where the bike is: the rider's, or the host's when parked.
func _is_mine() -> bool:
	return is_ridden_by_me() or (rider_id == 0 and multiplayer.is_server())


func _on_rider_stood(peer_id: int, standing: bool) -> void:
	if peer_id == rider_id:
		_rider_stands = standing


func _on_rider_changed(before: int) -> void:
	var me := multiplayer.get_unique_id()
	_reach.enabled = rider_id == 0
	_send_in = 0.0
	_crashed = false
	_rider_stands = false
	_standing = 0.0
	_settle()
	if before != 0:
		if before != me:
			_go_to_sent_place()
		velocity = Vector3.ZERO
		net_velocity = Vector3.ZERO
		_pitch_speed = 0.0
		_front_depth = 0.0
		_rear_depth = 0.0
		# It stays on its side after a crash, and stands up otherwise.
		lean = net_pose.w if absf(net_pose.w) > MAX_LEAN else 0.0
		net_pose.w = lean
		_previous = global_transform
		Events.ride_ended.emit(before, _find_exit() if before == me else global_transform)
	if rider_id == me:
		_go_to_sent_place()
		_previous = global_transform
		# The ground may only exist on this PC, so check it again here.
		_needs_ground = true
	_part("Kickstand").visible = rider_id == 0 and absf(lean) < MAX_LEAN
	_announce_rider()


func _announce_rider() -> void:
	if rider_id != 0:
		Events.ride_started.emit(rider_id, _seat, _holds)


# --- Riding -------------------------------------------------------------------------

## Pushes the body up where a wheel touches the ground, like a spring.
func _touch_ground(wheel: Wheel, gravity: float, delta: float) -> void:
	var up := global_basis.y
	var hub := to_global(wheel.hub)
	var radius := wheel.hub.y
	var highest := -INF
	# Three rays along the tyre, so it rolls over edges like a round wheel.
	for along: float in [-0.6, 0.0, 0.6]:
		var start := hub - global_basis.z * along * radius
		var hit := _ray(start + Vector3.UP * 0.9, start + Vector3.DOWN * (radius + 0.6))
		if hit.is_empty():
			continue
		var needed: float = hit.position.y + radius * sqrt(1.0 - along * along) - start.y
		if needed > MAX_KERB and hit.normal.y > 0.9:
			continue
		if needed > highest:
			highest = needed
			wheel.normal = hit.normal

	var push := highest * up.y
	if push < -data.droop_travel:
		wheel.touches = false
		wheel.push = -data.droop_travel
		wheel.normal = Vector3.UP
		return
	var push_speed := clampf((push - wheel.push) / delta, -4.0, 4.0)
	wheel.touches = true
	wheel.push = minf(push, data.bump_travel)

	# At rest each wheel carries half the weight. The spring gets stiffer when pressed in.
	var pressed := clampf(push / data.bump_travel, 0.0, 1.0)
	var spring := push / data.droop_travel * (1.0 + data.progression * pressed * pressed)
	var damping := data.bump_damping if push_speed > 0.0 else data.rebound_damping
	var force := clampf(gravity * 0.5 * (1.0 + spring) + damping * push_speed, 0.0, gravity * 5.0)
	var side := -signf(wheel.hub.z)
	# Along the slope the bike rides on, so that diving or rising does not push it.
	var away := (wheel.normal - global_basis.x * wheel.normal.dot(global_basis.x)).normalized()
	velocity += away * force * delta
	_pitch_speed += side * force * absf(wheel.hub.z) / PITCH_INERTIA * delta

	# Out of travel: move the bike out of the ground and take the hit.
	var too_far := push - data.bump_travel
	if too_far > 0.0:
		global_position += up * too_far * 0.5
		_pitch += side * too_far * 0.5 / absf(wheel.hub.z)
		var into := velocity.dot(wheel.normal)
		_landing_hit = maxf(_landing_hit, -into)
		if into < 0.0:
			velocity -= wheel.normal * into * 0.5


## Looks up how the ground under the wheels rides. Without [member ground_kind] it is dirt.
func _feel_ground(delta: float) -> void:
	var found := Vector4.ZERO
	var touching := 0
	for wheel: Wheel in [_front, _rear]:
		if wheel.touches:
			var place := to_global(Vector3(0.0, wheel.push, wheel.hub.z))
			var kind: int = ground_kind.call(place) if ground_kind.is_valid() else GroundGrip.DIRT_KIND
			found += GroundGrip.of(kind, _front_depth if wheel == _front else _rear_depth)
			touching += 1
	_ground = _ground.lerp(found / touching, 1.0 - exp(-8.0 * delta))


## The part of the normal grip that is left: [param ground] is what the ground gives.
func _grip_left(ground: float) -> float:
	return ground * lerpf(1.0, data.standing_grip, _standing) * (1.0 - 0.5 * _shaken)


## The engine uses more on full throttle and at high speed.
func _burn_fuel(throttle: float, delta: float) -> void:
	var fast := clampf(absf(velocity.dot(global_basis.z)) / data.top_speed, 0.0, 1.0)
	var power := maxf(throttle, 0.0) * lerpf(0.4, 1.0, fast)
	fuel = maxf(fuel - lerpf(data.idle_fuel, data.full_fuel, power) / 60.0 * delta, 0.0)


## Engine, brakes and rolling, along the direction the bike points. [param weight] is how
## hard the ground carries the bike, in m/s².
func _push_along(throttle: float, skid: bool, weight: float, delta: float) -> void:
	var forward := -global_basis.z
	var speed := velocity.dot(forward)
	var hold := weight * _grip_left(_ground.x)
	var most := data.grip * hold
	var wanted := 0.0
	# Stopping and rolling back use the same key, so wait a moment in between.
	_seconds_stopped = _seconds_stopped + delta if absf(speed) < 0.3 and throttle < 0.0 else 0.0
	var reversing := throttle < 0.0 and (speed < -0.3 or _seconds_stopped > REVERSE_AFTER_SECONDS)
	var braking := throttle < 0.0 and not reversing or throttle > 0.0 and speed < -0.5
	_brake = move_toward(_brake, absf(throttle) if braking else 0.0, 8.0 * delta)
	if braking or skid:
		wanted = data.braking * _brake
		if skid:
			wanted += data.rear_braking * lerpf(0.4, 1.0, _skid) * (0.4 if braking else 1.0)
		# The front wheel does most of the braking.
		most = data.braking_grip * hold * (
				(0.65 if _front.touches else 0.0) + (0.35 if _rear.touches else 0.0))
		wanted = -signf(speed) * minf(wanted, absf(speed) / delta)
		# Braking works against the path, which the nose points away from in a slide.
		forward = forward.rotated(global_basis.y, _slip + _slide)
	elif reversing:
		wanted = 6.0 * throttle if speed > -data.reverse_speed else 0.0
	elif throttle > 0.0 and (fuel > 0.0 or speed < FEET_SPEED):
		if fuel <= 0.0:
			wanted = throttle * FEET_PUSH
		elif _rear.touches and _front_depth < data.wading_depth:
			wanted = throttle * data.acceleration * (1.0 - pow(clampf(speed / data.top_speed, 0.0, 1.0), 2.0))
	elif absf(speed) < 0.6:
		wanted = -speed / delta
	else:
		wanted = -signf(speed) * (1.0 + 0.05 * absf(speed))
	var push := clampf(wanted, -most, most)
	velocity += forward * push * delta
	# Soft ground slows the wheels, more the faster they turn.
	var along := velocity.dot(forward)
	velocity -= forward * signf(along) * minf(_ground.z * (1.0 + 0.04 * absf(along)) * delta, absf(along))
	# The nose dives under braking and rises under power.
	if _front.touches and _rear.touches and (absf(speed) > 0.5 or throttle > 0.0):
		# Less so once that end is already light, or it would flip over on steep ground.
		var light := _front if push > 0.0 else _rear
		var room := clampf(1.0 + light.push / data.droop_travel, 0.0, 1.0)
		_pitch_speed += push * room * WEIGHT_HEIGHT / PITCH_INERTIA * delta


## Turns the bike, leans it into the corner, and keeps it from sliding sideways.
func _turn(throttle: float, gravity: float, weight: float, delta: float) -> void:
	var speed := velocity.dot(-global_basis.z)
	# The speed along the path, which the nose points away from in a slide.
	var fast := absf(speed) / cos(_slip + _slide)
	# Braking leaves a little less grip for the corner, and sliding a lot less.
	var hold := weight * _grip_left(_ground.y)
	var side_grip := data.cornering_grip * hold * (1.0 - 0.2 * _brake) * lerpf(1.0, SLIDE_GRIP, _skid)
	var tightest := minf(fast * fast / data.turning_radius, side_grip)
	_corner_towards(steering * tightest / gravity * signf(speed), delta)
	_lean_towards(clampf(atan(_corner) * data.lean_amount, -MAX_LEAN, MAX_LEAN), delta)

	var most := fast / data.turning_radius
	var turn_speed := clampf(gravity * _corner / maxf(fast, 0.5), -most, most)
	_yaw -= turn_speed * delta
	# The back slips when the corner takes most of the grip, and more on the throttle or the
	# brakes. In a slide with Space that takes over.
	var corner := clampf(_corner * gravity / maxf(side_grip, 0.1), -1.0, 1.0)
	var push := lerpf(0.35, 1.0, maxf(clampf(throttle, 0.0, 1.0), 0.8 * _brake))
	_swing_tail(corner * push * smoothstep(2.0, 8.0, speed) * (1.0 - _skid), delta)
	# The tyres hold the bike on its path, which the nose points away from when it slips.
	var side := global_basis.x.rotated(global_basis.y, _slip + _slide)
	var sideways := velocity.dot(side)
	var stop := 1.3 * side_grip * delta
	velocity -= side * clampf(sideways, -stop, stop)


## Slips the back out in a corner. The bike swings around its front wheel, and the path
## stays where the rider steers. [param slip] is how hard the rear tyre is pushed now, from
## -1 to 1. The longer that lasts, the further the back goes out.
func _swing_tail(slip: float, delta: float) -> void:
	var before := _slip
	var speed := velocity.dot(-global_basis.z)
	var calm := lerpf(1.0, data.standing_slip, _standing)
	var smooth := 1.0 - exp(-6.0 * delta)
	var growing := absf(slip) > absf(_load) and slip * _load >= 0.0
	_load = move_toward(_load, slip, delta / (data.slip_build if growing else data.slip_fade))
	_slip = lerpf(_slip, _load * deg_to_rad(data.rear_slip) * _ground.w * calm, smooth)

	var swing := _slip - before
	# With Space the back follows the bars, and goes out as far as the slide has built up.
	var target := 0.0
	if is_on_ground():
		target = steering * MAX_SLIDE * _skid * smoothstep(2.0, 5.0, speed)
	var slide := lerpf(_slide, target, smooth)
	# When it fades the nose stays where it points, and the path comes back to it.
	if absf(slide) > absf(_slide):
		swing += slide - _slide
	_slide = slide
	global_position += global_basis.x * swing * _front.hub.z
	_yaw -= swing
	_apply_rotation()


## Goes into and out of a corner smoothly, without swinging past the target.
func _corner_towards(target: float, delta: float) -> void:
	_corner_speed += ((target - _corner) * data.agility - 2.0 * _corner_speed) * data.agility * delta
	_corner += _corner_speed * delta


func _lean_towards(target: float, delta: float) -> void:
	lean = lerpf(lean, target, 1.0 - exp(-12.0 * delta))


# --- Water --------------------------------------------------------------------------

func _depth_at(wheel: Wheel) -> float:
	if not water_height.is_valid():
		return 0.0
	var bottom := to_global(Vector3(0.0, wheel.push, wheel.hub.z))
	var surface: float = water_height.call(bottom)
	return maxf(surface - bottom.y, 0.0)


## Water slows the bike, more when it is deep or fast. Too deep, and it stops.
func _wade(delta: float) -> void:
	var depth := maxf(_front_depth, _rear_depth)
	if depth <= 0.0:
		return
	var speed := velocity.length()
	var drag := minf(depth * (1.5 + 2.2 * speed), 14.0)
	var forward := -global_basis.z
	if _front_depth > data.wading_depth and velocity.dot(forward) > 0.0:
		drag = 30.0
	if speed > 0.01:
		velocity -= velocity / speed * minf(drag * delta, speed)


func _come_back_when_sunk(delta: float) -> void:
	var shallowest := minf(_front_depth, _rear_depth)
	if is_on_ground() and maxf(_front_depth, _rear_depth) < 0.1 and _front.normal.y > 0.85:
		_last_dry = global_transform
	_seconds_sunk = _seconds_sunk + delta if shallowest > data.wading_depth else 0.0
	if _seconds_sunk > SINK_SECONDS:
		place_at(_last_dry)


func _apply_rotation() -> void:
	basis = Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch)


## A hit that is not hard enough for a crash costs grip for a moment, and one from the side
## turns the bars away from it. Both parts go from 0 to 1, where a crash starts, and
## [param into] points into what it hit.
func _shake(hit_part: float, landing_part: float, into: Vector3) -> void:
	var size := inverse_lerp(SHAKE_FROM, 1.0, maxf(hit_part, landing_part))
	if size <= 0.0:
		return
	_shaken = maxf(_shaken, size)
	if hit_part > SHAKE_FROM:
		steering = clampf(steering - into.dot(global_basis.x) * size, -1.0, 1.0)


## Throws the rider off and leaves the bike on its side. [param speed] is how it was going
## before the hit, and [param impact] how hard the hit was. The harder, the further they fly.
func _crash(speed: Vector3, impact: float) -> void:
	_crashed = true
	var hard := clampf(inverse_lerp(data.crash_speed, data.top_speed, impact), 0.0, 1.0)
	# The rider keeps going along what they hit, and less into it.
	var throw := (velocity * 0.75 + (speed - velocity) * 0.4).limit_length(16.0)
	throw.y = maxf(throw.y, 0.0) + lerpf(1.5, 4.0, hard)
	_put_on_ground()
	velocity = Vector3.ZERO
	steering = 0.0
	lean = LYING_LEAN if lean >= 0.0 else -LYING_LEAN
	_send()
	Events.rider_thrown.emit(rider_id, throw, impact)
	_ask_to_get_off.rpc_id(1, net_position, net_pose, fuel)


func _come_back_when_lost(delta: float) -> void:
	if _front.touches and _rear.touches:
		_last_safe = global_transform
	_seconds_in_air = 0.0 if is_on_ground() or get_slide_collision_count() > 0 else _seconds_in_air + delta
	if _seconds_in_air > LOST_AFTER_SECONDS:
		place_at(_last_safe)


# --- Saving -------------------------------------------------------------------------

func _section() -> StringName:
	return StringName("motorcycle_" + name)


func _to_values() -> Dictionary:
	# In deep water it would be back on the bank in a moment.
	var is_sunk := minf(_front_depth, _rear_depth) > data.wading_depth
	return { "place": _last_dry if is_sunk else global_transform, "fuel": fuel }


func _from_values(values: Dictionary) -> void:
	if values.has("place"):
		_set_place(values["place"])
		fuel = clampf(values["fuel"], 0.0, data.tank_size)


# --- Placing ------------------------------------------------------------------------

func _set_place(place: Transform3D) -> void:
	global_position = place.origin
	_yaw = place.basis.get_euler().y
	_pitch = 0.0
	_pitch_speed = 0.0
	lean = 0.0
	velocity = Vector3.ZERO
	_settle()
	_brake = 0.0
	_seconds_in_air = 0.0
	_seconds_sunk = 0.0
	_needs_ground = true
	_apply_rotation()
	_previous = global_transform
	_last_safe = global_transform
	_last_dry = global_transform
	_send()


## Forgets the corner it was in and how the tail was swinging.
func _settle() -> void:
	_corner = 0.0
	_corner_speed = 0.0
	_load = 0.0
	_skid = 0.0
	_slip = 0.0
	_slide = 0.0
	_shaken = 0.0


func _go_to_sent_place() -> void:
	position = net_position
	_pitch = net_pose.x
	_yaw = net_pose.y
	_apply_rotation()


## Stands the bike on the ground below, or above if it starts underground.
func _put_on_ground() -> bool:
	var forward := Basis(Vector3.UP, _yaw) * Vector3.FORWARD
	for reach: float in [1.5, 300.0]:
		var front := _ground_at(global_position - forward * _front.hub.z, reach)
		var rear := _ground_at(global_position - forward * _rear.hub.z, reach)
		if front.is_empty() or rear.is_empty():
			continue
		var middle: Vector3 = (front.position + rear.position) / 2.0
		var rise: float = front.position.y - rear.position.y
		global_position.y = middle.y
		_pitch = clampf(atan2(rise, _rear.hub.z - _front.hub.z), -MAX_PITCH, MAX_PITCH)
		_front.push = 0.0
		_rear.push = 0.0
		_apply_rotation()
		_previous = global_transform
		return true
	return false


func _ground_at(place: Vector3, above: float) -> Dictionary:
	return _ray(place + Vector3.UP * above, place + Vector3.DOWN * 300.0)


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(from, to, GROUND_LAYER))


## A free spot to stand next to the bike: left, right, then behind.
func _find_exit() -> Transform3D:
	var turn := Basis(Vector3.UP, _yaw)
	var body := CapsuleShape3D.new()
	body.radius = 0.35
	body.height = 1.6
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	for offset: Vector3 in [Vector3(-0.95, 0, 0.1), Vector3(0.95, 0, 0.1), Vector3(0, 0, 1.9)]:
		var spot := global_position + turn * offset
		var ground := _ray(spot + Vector3.UP * 1.5, spot + Vector3.DOWN * 2.0)
		if ground.is_empty():
			continue
		query.transform.origin = ground.position + Vector3.UP * 1.1
		if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return Transform3D(turn, ground.position + Vector3.UP * 0.05)
	return Transform3D(turn, global_position + Vector3.UP * 1.3)


func _bring_nearest() -> void:
	var camera := get_viewport().get_camera_3d()
	var bikes := get_tree().get_nodes_in_group(GROUP).filter(
			func(bike: Motorcycle) -> bool: return bike.rider_id == 0)
	if camera == null or bikes.is_empty():
		return
	var eye := camera.global_position
	var turn := Basis(Vector3.UP, camera.global_rotation.y)
	var spot := eye + turn * Vector3(0.0, 0.0, -8.0)
	var ground := _ground_at(spot, 3.0)
	if not ground.is_empty():
		spot = ground.position
	_nearest_of(bikes, eye)._ask_to_move.rpc_id(1, Transform3D(turn.rotated(Vector3.UP, PI / 2.0), spot))


## Fills the tank of the nearest bike up to [param part], where 1 is full.
func _fill_nearest(part: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var bike := _nearest_of(get_tree().get_nodes_in_group(GROUP), camera.global_position)
		bike.add_fuel(bike.data.tank_size * part - bike.fuel)


func _nearest_of(bikes: Array[Node], eye: Vector3) -> Motorcycle:
	var nearest: Motorcycle = bikes[0]
	for bike: Motorcycle in bikes:
		if bike.global_position.distance_squared_to(eye) < nearest.global_position.distance_squared_to(eye):
			nearest = bike
	return nearest


# --- Looks --------------------------------------------------------------------------

func _send() -> void:
	net_position = position
	net_pose = Vector4(_pitch, _yaw, steering, lean)
	net_velocity = velocity
	net_wheels = Vector2(_front.push, _rear.push)


## Wobbles the back wheel and the tail on sand and snow, more the faster it goes, unless the
## rider stands.
func _wobble_tail(delta: float) -> void:
	var full := maxf(data.top_speed, data.wobble_from + 1.0)
	var size := clampf(inverse_lerp(data.wobble_from, full, get_speed()), 0.0, 1.0)
	if _rider_stands or not _is_on_sand_or_snow():
		size = 0.0
	# Half a second to fade in or out, because the ground can change within a metre.
	_wobble_size = move_toward(_wobble_size, size, 2.0 * delta)
	_wobble_time += delta
	# Two waves together, so it is not too regular.
	var wave := sin(_wobble_time * TAU * data.wobble_rate) * (0.8 + 0.2 * sin(_wobble_time * 2.7))
	_wobble = wave * _wobble_size * deg_to_rad(data.wobble)


func _is_on_sand_or_snow() -> bool:
	if not ground_kind.is_valid():
		return false
	var kind: int = ground_kind.call(_visual.to_global(Vector3(0.0, _rear.push, _rear.hub.z)))
	return kind == SAND or kind == SNOW


func _move_parts(delta: float) -> void:
	var speed := get_speed()
	# The bars turn less at speed, because the bike leans instead.
	var angle := steering * MAX_BAR_ANGLE / (1.0 + absf(speed) * 0.25)
	# When the back slides out, the front wheel keeps pointing where the bike goes.
	if speed > 3.0:
		angle -= clampf(_slide_angle(), -0.4, 0.4)
	_bars.basis = _bars_rest * Basis(Vector3.UP, -angle)
	_front.arm.position = _front.arm_rest.origin + Vector3.UP * _front.push
	# The wobble turns the swingarm and the tail to the side, around the front of the swingarm.
	var turn := Basis(Vector3.UP, _wobble)
	var hinge := _rear.arm_rest.origin
	_rear.arm.basis = turn * _rear.arm_rest.basis * Basis(Vector3.RIGHT, _rear.push / 0.6)
	_tail.transform = Transform3D(turn, hinge - turn * hinge) * _tail_rest
	# Pulling away hard spins the rear wheel faster than the ground goes by.
	var spin := 8.0 * _rear.slip * clampf(_gain / 4.0, 0.0, 1.0)
	_front.tyre.rotate_object_local(Vector3.RIGHT, -speed / _front.hub.y * delta)
	_rear.tyre.rotate_object_local(Vector3.RIGHT, -(speed + spin) / _rear.hub.y * delta)


## The angle between where the bike points and where it goes. Works on every PC.
func _slide_angle() -> float:
	return atan2(-_seen_velocity.dot(global_basis.x), maxf(absf(_seen_velocity.dot(global_basis.z)), 1.0))


## Tells the ground where the wheels roll, for dust and marks. It is worked out from what
## every PC knows about the bike, so it is the same for all players.
func _report_wheels(delta: float) -> void:
	var along := get_speed()
	_gain = lerpf(_gain, (along - _speed_before) / maxf(delta, 0.001), 1.0 - exp(-10.0 * delta))
	_speed_before = along
	if rider_id == 0:
		_front.slip = 0.0
		_rear.slip = 0.0
		return
	# The slip of normal riding stays small. Only the rear brake or a bad landing slides fully.
	var sliding := minf(clampf((absf(_seen_velocity.dot(global_basis.x)) - 0.8) / 4.0, 0.0, 1.0),
			absf(_slide_angle()) / FULL_SLIDE)
	# Pulling away hard spins the rear wheel, and braking hard drags both.
	var spinning := clampf((_gain - 4.0) / 6.0, 0.0, 1.0)
	var dragging := clampf((-_gain - 5.0) / 5.0, 0.0, 1.0)
	for wheel: Wheel in [_front, _rear]:
		var on_ground := wheel.push > -data.droop_travel + 0.002
		var slip := 0.0
		if on_ground:
			# The front wheel follows the path and hardly slides.
			slip = maxf(sliding * 0.3 if wheel == _front else maxf(sliding, spinning), dragging)
		# It builds up and fades like the slip itself.
		var seconds := data.slip_build if slip > wheel.slip else data.slip_fade
		wheel.slip = move_toward(wheel.slip, slip, delta / seconds)
		if on_ground:
			var place := _visual.to_global(Vector3(0.0, wheel.push, wheel.hub.z))
			Events.wheel_rolled.emit(wheel.tyre, place, _visual.global_basis.y, _seen_velocity, wheel.slip,
					_front.tyre if wheel == _rear else null)


func _make_wheel(arm: String, tyre: String) -> Wheel:
	var wheel := Wheel.new()
	wheel.arm = _part(arm)
	wheel.arm_rest = wheel.arm.transform
	wheel.tyre = _part(tyre)
	wheel.hub = to_local(wheel.tyre.global_position)
	return wheel


func _part(part_name: String) -> Node3D:
	return _model.find_child(part_name)
