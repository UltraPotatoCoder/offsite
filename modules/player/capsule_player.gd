class_name CapsulePlayer
extends CharacterBody3D
## The player, who walks, rides, eats, falls, gets hurt and dies. The capsule is only what
## bumps into things: the visible body is the Survivor node.
## Each PC moves its own player, and the synchronizer sends it to the others.

## The player on this PC stands at a river with empty bottles to fill. The level passes it on.
signal wants_to_fill_bottles

## What the body is doing on foot. The others see it too.
enum Stance { STAND, CROUCH, SWIM, CLIMB }

# Speeds in m/s. Shift is the fast one.
const WALK_SPEED := 3.0
const RUN_SPEED := 6.5
const CROUCH_SPEED := 1.6
const SWIM_SPEED := 2.0
const FAST_SWIM_SPEED := 3.2
const JUMP_SPEED := 5.0
## How quickly the speed changes, in m/s², on the ground and in the air.
const GROUND_GRIP := 30.0
const AIR_GRIP := 8.0
const STANDING_HEIGHT := 1.8
const CROUCHING_HEIGHT := 1.2
## Walls between these heights can be climbed with Space. Lower ones are a normal jump.
const MIN_CLIMB := 0.45
const MAX_CLIMB := 1.7
## Climbing out of water starts lower down.
const SWIM_CLIMB_EXTRA := 0.5
## Water deeper than this, measured from the feet, makes the player swim.
const SWIM_DEPTH := 1.3
## How deep the feet hang while swimming, which keeps the head above the water.
const FLOAT_DEPTH := 1.35
## Crouching in deeper water than this would put the head under.
const CROUCH_DEPTH := 0.5
## Flying is only for testing. Shift crosses the whole map in under a minute.
const FLY_SPEED := 30.0
const FAST_FLY_SPEED := 400.0
const MOUSE_SENSITIVITY := 0.003
const MAX_HEALTH := 100.0
const HEAL_AFTER_SECONDS := 8.0
const HEAL_PER_SECOND := 2.0
## What a night's sleep gives back, and what somebody has who wakes up after dying.
const SLEEP_HEALS := 60.0
const HEALTH_AFTER_DYING := 60.0
## Moving faster than this on foot is running, which makes you hungry sooner.
const TIRING_SPEED := 4.0
## The shortest and longest time on the ground after a fall.
const DOWN_SECONDS := Vector2(1.8, 6.0)
const STAND_UP_SECONDS := 0.35
const COLOURS: Array[Color] = [
	Color("b5392b"), Color("3f7cac"), Color("d9a441"), Color("6a994e"),
]

## Tells how high the water surface is at a position. The level sets it, and without it
## there is no water.
static var water_height := Callable()
## Water at this height or lower is the salty sea, which nobody can drink. The level sets it.
static var sea_level := -INF

## Set before the node enters the tree.
var peer_id := 1
var slot := 0
var flying := false

## Sent to the others, so that they see the fall too.
@export var fall_speed := Vector3.ZERO
@export var is_down := false:
	set(value):
		if value != is_down:
			is_down = value
			if is_node_ready():
				_on_down_changed()

## Standing up on the bike. Sent to the others too.
@export var is_standing := false:
	set(value):
		if value != is_standing:
			is_standing = value
			Events.rider_stood.emit(peer_id, value)

@export var stance := Stance.STAND:
	set(value):
		if value != stance:
			stance = value
			_stance_seconds = 0.0
			if is_node_ready():
				_on_stance_changed()

## Dead until [method wake_up]. The body lies where it fell. Sent to the others too.
@export var is_dead := false

var health := MAX_HEALTH
var needs := Needs.new()
## From 0 to 1. Step 7 sets it from the gear you wear.
var protection := 0.0

var _seat: Node3D
var _holds: Array[Node3D] = []
## 0 when sitting on the bike, 1 when standing.
var _standing := 0.0
var _seconds_down := 0.0
var _seconds_since_hurt := 0.0
var _last_position := Vector3.ZERO
var _seen_speed := Vector3.ZERO
var _ride_speed := 0.0
var _stance_seconds := 0.0
var _climb_from := Vector3.ZERO
var _climb_to := Vector3.ZERO
## From 0 to 1, and how long the whole climb takes.
var _climbed := 0.0
var _climb_seconds := 1.0
var _shape := CapsuleShape3D.new()

@onready var _survivor: Survivor = $Survivor
@onready var _pivot: PlayerCamera = $CameraPivot
@onready var _camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var _interactor: PlayerInteractor = $Interactor
@onready var _waterside: Waterside = $Waterside


func _enter_tree() -> void:
	set_multiplayer_authority(peer_id)


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOURS[slot]
	_survivor.set_accent(material)
	$NameLabel.text = "Player %d" % (slot + 1)
	$NameLabel.visible = not is_multiplayer_authority()
	# Every player needs their own, because crouching changes it.
	_shape.radius = 0.4
	$CollisionShape3D.shape = _shape

	set_physics_process(is_multiplayer_authority())
	set_process_unhandled_input(is_multiplayer_authority())
	_pivot.setup(_survivor)
	_pivot.set_process(is_multiplayer_authority())
	_pivot.set_process_unhandled_input(is_multiplayer_authority())
	if is_multiplayer_authority():
		$CameraPivot/SpringArm3D.add_excluded_object(get_rid())
		_camera.make_current()
		_change_health(0.0)
		_interactor.active = true
		_waterside.active = true
		_waterside.drank.connect(_drink_from_river)
		_waterside.filled_bottles.connect(wants_to_fill_bottles.emit)
		_add_test_buttons()
	_on_stance_changed()

	_last_position = global_position
	Events.ride_started.connect(_on_ride_started)
	Events.ride_ended.connect(_on_ride_ended)
	Events.rider_thrown.connect(_on_rider_thrown)
	Events.riders_requested.emit()
	if is_down:
		_on_down_changed()


func _unhandled_input(event: InputEvent) -> void:
	if _seat != null:
		if event.is_action_pressed("stand_on_bike"):
			is_standing = not is_standing
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		_pivot.rotation.x = clampf(_pivot.rotation.x - event.relative.y * MOUSE_SENSITIVITY, -1.2, 0.6)
	elif event.is_action_pressed("fly") and OS.is_debug_build():
		flying = not flying
		stance = Stance.STAND
		$CollisionShape3D.disabled = flying
		velocity = Vector3.ZERO


## Turns the body and camera, in radians. 0 is north, a quarter turn is west. Call it
## before moving the player somewhere else: it also stops a climb.
func look_towards(yaw: float) -> void:
	stance = Stance.STAND
	# A body that was thrown off a bike is not upright.
	rotation = Vector3(0.0, yaw, 0.0)
	_pivot.rotation.x = -0.15


func _physics_process(delta: float) -> void:
	# While a menu is open the keys do nothing.
	var has_controls := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var input := Vector2.ZERO
	if has_controls:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if flying:
		if has_controls:
			_fly(input)
		return
	if stance == Stance.CLIMB:
		_climb(delta)
		return

	var depth := _depth_at(global_position)
	_choose_stance(depth, has_controls and Input.is_action_pressed("crouch"))
	if has_controls and Input.is_action_just_pressed("jump"):
		if _start_climb():
			return
		if stance == Stance.STAND and is_on_floor():
			velocity.y = JUMP_SPEED

	var wanted := basis * Vector3(input.x, 0.0, input.y) * _pace(input, depth)
	if stance == Stance.SWIM:
		wanted.y = clampf((depth - FLOAT_DEPTH) * 4.0, -3.0, 3.0)
		velocity = velocity.lerp(wanted, 1.0 - exp(-5.0 * delta))
	else:
		if not is_on_floor():
			velocity += get_gravity() * delta
		var grip := GROUND_GRIP if is_on_floor() else AIR_GRIP
		var along := Vector2(velocity.x, velocity.z).move_toward(Vector2(wanted.x, wanted.z), grip * delta)
		velocity.x = along.x
		velocity.z = along.y
	var falling := -velocity.y
	var was_on_floor := is_on_floor()
	move_and_slide()
	if is_on_floor() and not was_on_floor:
		_land(falling, Vector3(velocity.x, -2.0, velocity.z))


func _choose_stance(depth: float, wants_to_crouch: bool) -> void:
	# Swimming ends in shallower water than it starts, so it does not switch back and forth.
	var still_swims := stance == Stance.SWIM and depth > (1.2 if is_on_floor() else 1.0)
	if depth > SWIM_DEPTH or still_swims:
		stance = Stance.SWIM
	elif (wants_to_crouch and depth < CROUCH_DEPTH) or (stance == Stance.CROUCH and not _has_headroom()):
		stance = Stance.CROUCH
	else:
		stance = Stance.STAND


## The speed for the keys that are held. Running only works forwards.
func _pace(input: Vector2, depth: float) -> float:
	var fast := input.y < -0.1 and Input.is_action_pressed("sprint")
	if stance == Stance.SWIM:
		return FAST_SWIM_SPEED if fast else SWIM_SPEED
	if stance == Stance.CROUCH:
		return CROUCH_SPEED
	# Wading is slower, the deeper the water.
	return (RUN_SPEED if fast else WALK_SPEED) * lerpf(1.0, 0.5, clampf(depth / SWIM_DEPTH, 0.0, 1.0))


func _depth_at(place: Vector3) -> float:
	if not water_height.is_valid():
		return 0.0
	var surface: float = water_height.call(place)
	return maxf(surface - place.y, 0.0)


## Goes where the camera looks, with Space to rise and Ctrl to sink.
func _fly(input: Vector2) -> void:
	var direction := _camera.global_basis * Vector3(input.x, 0.0, input.y)
	direction.y += Input.get_axis("fly_down", "jump")
	velocity = direction.limit_length() * (FAST_FLY_SPEED if Input.is_action_pressed("sprint") else FLY_SPEED)
	move_and_slide()


# --- Climbing -----------------------------------------------------------------------

## Climbs onto what is in front, if it is a wall that is low enough with room on top.
func _start_climb() -> bool:
	var ahead := -global_basis.z
	var highest := MAX_CLIMB + (SWIM_CLIMB_EXTRA if stance == Stance.SWIM else 0.0)
	for height: float in [0.35, 0.8, 1.2, 1.6, 2.1]:
		if height > highest:
			break
		var from := global_position + Vector3.UP * height
		var wall := _ray(from, from + ahead * 0.8)
		if wall.is_empty():
			continue
		var face: Vector3 = wall["position"]
		var normal: Vector3 = wall["normal"]
		# A slope is for walking, and a wall has to be in front and not alongside.
		if absf(normal.y) > 0.5 or normal.dot(ahead) > -0.4:
			continue
		var above := face + ahead * 0.1
		above.y = global_position.y + highest
		var top := _ray(above, above + Vector3.DOWN * (highest - MIN_CLIMB))
		if top.is_empty() or (top["normal"] as Vector3).y < 0.7:
			continue
		var rise := (top["position"] as Vector3).y - global_position.y
		var over := ahead * (from.distance_to(face) + 0.3)
		# A little higher than the top, so that a rough edge is not in the way.
		var lifted := Vector3.UP * (rise + 0.15)
		if _is_free(global_position, lifted) and _is_free(global_position + lifted, over):
			_climb_from = global_position
			_climb_to = global_position + over + Vector3.UP * (rise + 0.02)
			_climbed = 0.0
			_climb_seconds = 0.35 + 0.25 * rise
			velocity = Vector3.ZERO
			stance = Stance.CLIMB
			return true
	return false


## First up along the wall, then over the edge.
func _climb(delta: float) -> void:
	_climbed = minf(_climbed + delta / _climb_seconds, 1.0)
	var place := _climb_from.lerp(_climb_to, smoothstep(0.55, 1.0, _climbed))
	place.y = lerpf(_climb_from.y, _climb_to.y, smoothstep(0.0, 0.7, _climbed))
	global_position = place
	if _climbed >= 1.0:
		stance = Stance.STAND if _has_headroom() else Stance.CROUCH


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


## True when a crouching body can move from [param place] without bumping into anything.
func _is_free(place: Vector3, motion: Vector3) -> bool:
	var query := _body_query(place + Vector3.UP * 0.05, CROUCHING_HEIGHT - 0.1)
	query.motion = motion
	return get_world_3d().direct_space_state.cast_motion(query)[0] >= 1.0


func _has_headroom() -> bool:
	# From a bit above the feet, so that sloping ground does not count.
	var query := _body_query(global_position + Vector3.UP * 0.15, STANDING_HEIGHT - 0.15)
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## A body slightly thinner than the real one, with its lowest point at [param feet].
func _body_query(feet: Vector3, height: float) -> PhysicsShapeQueryParameters3D:
	var body := CapsuleShape3D.new()
	body.radius = 0.35
	body.height = height
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.transform.origin = feet + Vector3.UP * height / 2.0
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return query


## Runs on every PC, so that a crouching player is also low for the others.
func _on_stance_changed() -> void:
	_shape.height = CROUCHING_HEIGHT if stance == Stance.CROUCH else STANDING_HEIGHT
	$CollisionShape3D.position.y = _shape.height / 2.0
	match stance:
		Stance.CROUCH:
			_pivot.set_height(0.95, true)
		Stance.SWIM:
			_pivot.set_height(1.75, true)
		Stance.CLIMB:
			_pivot.set_height(1.6, true)
		_:
			_pivot.set_height(1.6, false)


func _process(delta: float) -> void:
	_stance_seconds += delta
	if is_multiplayer_authority() and not is_dead:
		_live(delta)

	if is_down:
		_seconds_down += delta
		if is_multiplayer_authority():
			global_position = _survivor.hips_transform().origin
			# Nobody stays lying in deep water.
			var in_water := _depth_at(global_position) > 0.8 and _seconds_down > 0.8
			var has_rested := _survivor.is_lying_still() and _seconds_down > DOWN_SECONDS.x
			if not is_dead and (in_water or has_rested or _seconds_down > DOWN_SECONDS.y):
				_stand_up()
	elif is_instance_valid(_seat):
		global_transform = _seat.global_transform
		_standing = move_toward(_standing, float(is_standing), delta / STAND_UP_SECONDS)
		# Worked out from the movement, as below.
		var speed := global_position.distance_to(_last_position) / maxf(delta, 0.001)
		_ride_speed = lerpf(_ride_speed, minf(speed, 60.0), 1.0 - exp(-5.0 * delta))
		_survivor.ride(_holds, smoothstep(0.0, 1.0, _standing), _ride_speed)
	else:
		# Worked out from the movement, so it is the same for players on other PCs.
		var moved := (global_position - _last_position) / maxf(delta, 0.001)
		_seen_speed = _seen_speed.lerp(moved.limit_length(20.0), 1.0 - exp(-12.0 * delta))
		var in_air := absf(_seen_speed.y) > 2.0 and absf(_seen_speed.y) > Vector2(_seen_speed.x, _seen_speed.z).length()
		var on_floor := is_on_floor() if is_multiplayer_authority() else not in_air
		var moving := global_basis.inverse() * _seen_speed
		match stance:
			Stance.CROUCH:
				_survivor.crouch(moving, delta)
			Stance.SWIM:
				_survivor.swim(moving, delta)
			Stance.CLIMB:
				_survivor.climb(_stance_seconds, delta)
			_:
				_survivor.walk(moving, on_floor, delta)
	_last_position = global_position


# --- Riding -------------------------------------------------------------------------

func _on_ride_started(rider_id: int, seat: Node3D, holds: Array[Node3D]) -> void:
	if rider_id != peer_id or _seat == seat:
		return
	if is_down and is_multiplayer_authority():
		is_down = false
	if is_multiplayer_authority():
		stance = Stance.STAND
	flying = false
	_seat = seat
	_holds = holds
	_standing = 0.0
	_ride_speed = 0.0
	_last_position = seat.global_position
	_survivor.wear_helmet(true)
	_set_on_foot(false)
	_pivot.ride(seat)
	# For somebody who joined late, when this player was already standing.
	if is_standing:
		Events.rider_stood.emit(peer_id, true)


func _on_ride_ended(rider_id: int, exit: Transform3D) -> void:
	if rider_id != peer_id or _seat == null:
		return
	_leave_seat()
	global_transform = exit
	_last_position = global_position
	if not is_down:
		_set_on_foot(true)
		_pivot.walk()


func _leave_seat() -> void:
	_seat = null
	if is_multiplayer_authority():
		is_standing = false
	_survivor.wear_helmet(false)


## Turns walking and bumping into things on or off.
func _set_on_foot(on_foot: bool) -> void:
	velocity = Vector3.ZERO
	$CollisionShape3D.set_deferred("disabled", not on_foot)
	$NameLabel.position.y = 2.1 if on_foot else 1.3
	set_physics_process(on_foot and is_multiplayer_authority())
	_interactor.active = on_foot and is_multiplayer_authority()
	_waterside.active = on_foot and is_multiplayer_authority()
	set_process_unhandled_input(is_multiplayer_authority() and not is_down)


# --- Eating and sleeping ------------------------------------------------------------
# Only for the player's own PC, like everything about health.

## Time makes the player hungry and thirsty, and heals them when they are not.
func _live(delta: float) -> void:
	var runs := _seat == null and not is_down and Vector2(_seen_speed.x, _seen_speed.z).length() > TIRING_SPEED
	_hurt(needs.pass_time(delta, Needs.RUNNING if runs else 1.0))
	_seconds_since_hurt += delta
	if health < MAX_HEALTH and not is_dead and _seconds_since_hurt > HEAL_AFTER_SECONDS and needs.can_heal():
		_change_health(HEAL_PER_SECOND * delta)
	Events.needs_changed.emit(needs.food, needs.water, needs.sick_seconds > 0.0)


## Why using this item would be a waste now, or empty when it helps.
func refusal(item: ItemData) -> String:
	return needs.refusal(item, health < MAX_HEALTH)


## Eats, drinks or uses one of an item.
func use(item: ItemData) -> void:
	if not is_dead:
		needs.use(item)
		_change_health(item.heals)


func _drink_from_river() -> void:
	if needs.water < Needs.FULL_ENOUGH:
		needs.drink_from_river()
	else:
		Events.player_told.emit("You're not thirsty")


## [param seconds] is how long the night would take awake.
func sleep(seconds: float) -> void:
	var was_sick := needs.sick_seconds > 0.0
	needs.sleep(seconds)
	if needs.can_heal() and not was_sick:
		_change_health(SLEEP_HEALS)


## Ends being dead. Move the player to where they wake up right after it.
func wake_up() -> void:
	is_dead = false
	needs.wake_after_dying()
	_seconds_since_hurt = 0.0
	_change_health(HEALTH_AFTER_DYING - health)
	is_down = false


## For the save file, together with the place, which the level knows best.
func to_values() -> Dictionary:
	var values := needs.to_values()
	values["health"] = health
	return values


## Somebody who was saved while dead has no health, and the level wakes them up.
func from_values(values: Dictionary) -> void:
	needs.from_values(values)
	_change_health(values.get("health", MAX_HEALTH) - health)


func _add_test_buttons() -> void:
	TestMenu.add_slider(self, "Survival", "Food", 0.0, Needs.FULL,
			func() -> float: return needs.food, func(value: float) -> void: needs.food = value)
	TestMenu.add_slider(self, "Survival", "Water", 0.0, Needs.FULL,
			func() -> float: return needs.water, func(value: float) -> void: needs.water = value)
	TestMenu.add_slider(self, "Survival", "Health", 1.0, MAX_HEALTH,
			func() -> float: return health, func(value: float) -> void: _change_health(value - health))
	TestMenu.add_button(self, "Survival", "Get sick", needs.drink_from_river)
	TestMenu.add_button(self, "Survival", "Die", func() -> void: _hurt(health))


# --- Falling and health -------------------------------------------------------------

## Hurts this player from outside, such as with a bite or a bullet. Call it on the host, who
## decides what hits whom. It works for every player.
func hurt(amount: float) -> void:
	_get_hurt.rpc_id(peer_id, amount)


@rpc("any_peer", "call_local", "reliable")
func _get_hurt(amount: float) -> void:
	# The player's own PC keeps their health, but only the host may send this.
	if multiplayer.get_remote_sender_id() == 1:
		_hurt(amount)


func _on_rider_thrown(rider_id: int, speed: Vector3, impact: float) -> void:
	if rider_id == peer_id and is_multiplayer_authority():
		_knock_down(speed)
		_hurt(Falls.damage(impact, protection))


func _land(impact: float, speed: Vector3) -> void:
	if impact > Falls.KNOCK_DOWN_SPEED:
		_knock_down(speed)
	_hurt(Falls.damage(impact, protection))


func _knock_down(speed: Vector3) -> void:
	fall_speed = speed
	is_down = true


func _stand_up() -> void:
	var hips := _survivor.hips_transform().origin
	var hit := get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(hips + Vector3.UP * 0.6, hips + Vector3.DOWN * 3.0, 1))
	global_transform = Transform3D(
			Basis(Vector3.UP, _pivot.global_rotation.y), hit.get("position", hips) + Vector3.UP * 0.05)
	is_down = false


## Runs on every PC. Each one lets its own copy of the body tumble.
func _on_down_changed() -> void:
	if is_down:
		_leave_seat()
		if is_multiplayer_authority():
			stance = Stance.STAND
		_seconds_down = 0.0
		_set_on_foot(false)
		_survivor.fall(fall_speed)
		_pivot.watch_fall()
	else:
		_survivor.get_up(_survivor.hips_transform())
		_last_position = global_position
		_seen_speed = Vector3.ZERO
		_set_on_foot(true)
		_pivot.walk()


func _hurt(amount: float) -> void:
	if amount > 0.0 and not is_dead:
		_seconds_since_hurt = 0.0
		_change_health(-amount)
		if health <= 0.0:
			_die()


## The body drops and stays there. The level decides what happens next, and a bike lets go
## of its rider.
func _die() -> void:
	is_dead = true
	flying = false
	Events.player_died.emit(peer_id)
	if not is_down:
		_knock_down(velocity)


func _change_health(change: float) -> void:
	health = clampf(health + change, 0.0, MAX_HEALTH)
	Events.health_changed.emit(health, MAX_HEALTH)
