class_name Animal
extends Node3D
## One animal. It grazes and wanders with its herd, and runs away or attacks when it notices
## somebody. The host decides everything, and the other PCs show what the host sends.
## The pieces it is made of are in the parts folder, and the numbers in its AnimalData.

enum Mood { GRAZE, ROAM, WATCH, FLEE, HUNT, DEAD }

const SENSE_EVERY := 0.25
## How long the body lies there.
const GONE_AFTER := 60.0
## Forgets what it was watching, fleeing from or hunting after this long without noticing it.
const FORGET_AFTER := 4.0
const LONGEST_WALK := 25.0
## How quickly the other PCs catch up with what the host sent.
const CATCH_UP := 10.0
## Further behind than this they jump to the right place, such as just after joining.
const SNAP_DISTANCE := 8.0

## It bit somebody. Only on the host.
signal bit(prey: SenseTarget, damage: float)

## Set these before it enters the tree.
var data: AnimalData
var around: Surroundings
var antlers := false
## Returns an Array[SenseTarget] with everybody who can be noticed. Only needed on the host.
var targets := Callable()

## Only on the host.
var herd: Herd

# Sent by the host.
var sent_place := Vector3.ZERO
var sent_turn := 0.0
var sent_pace := 0.0
var mood := Mood.GRAZE
var is_biting := false

## Whom it is watching, fleeing from or hunting.
var _other: SenseTarget
var _unnoticed_for := 0.0
var _mood_left := 0.0
var _resting_left := 0.0
var _goal := Vector3.ZERO
var _until_sense := randf() * SENSE_EVERY
var _dodge := randf() * TAU

@onready var life: Life = $Life
@onready var _mover: GroundMover = $Mover
@onready var _senses: Senses = $Senses
@onready var _bite: Strike = $Bite
@onready var _body: AnimalBody = $Body


func _ready() -> void:
	var size := data.shape.leg_length + data.shape.body_height
	_body.walk_speed = data.walk_speed
	_body.run_speed = data.run_speed
	_body.build(data.shape, antlers, clampf(size * 260.0, 90.0, 400.0))
	_mover.around = around
	_mover.turn_speed = data.turn_speed
	_mover.steepest = data.steepest
	_mover.wade_depth = data.wade_depth
	_mover.chest_height = maxf(data.shape.leg_length * 0.8, 0.25)
	_senses.around = around
	_senses.sight = data.sight
	_senses.sight_angle = data.sight_angle
	_senses.hearing = data.hearing
	_senses.eye_height = size
	life.most = data.health
	life.health = data.health
	_bite.damage = data.damage
	_bite.reach = data.bite_reach
	_bite.pause = data.bite_pause
	sent_place = position
	sent_turn = rotation.y
	var decides := is_multiplayer_authority()
	for part: Node in [life, _mover, _senses, _bite]:
		part.set_physics_process(decides)
	if not decides:
		return
	life.was_hurt.connect(_on_hurt)
	life.died.connect(_on_died)
	_bite.landed.connect(_on_bite_landed)
	_graze()


## Joins a group. Only on the host, which has to do this right after adding the animal.
func join(group: Herd) -> void:
	herd = group
	herd.add(self)
	herd.alarmed.connect(_on_alarmed)
	herd.called.connect(_on_called)


func is_dead() -> bool:
	return mood == Mood.DEAD


## From how many metres others hear it.
func noise() -> float:
	return 4.0 if sent_pace < 0.2 else 10.0 if sent_pace < data.walk_speed * 1.5 else 30.0


func as_target() -> SenseTarget:
	return SenseTarget.new(data.id, get_instance_id(), global_position, noise())


func _process(delta: float) -> void:
	if not is_multiplayer_authority():
		var share := 1.0 - exp(-CATCH_UP * delta)
		# The host sends the place a few times a second. In between it goes on at its own speed.
		sent_place += Vector3.FORWARD.rotated(Vector3.UP, sent_turn) * sent_pace * delta
		position = sent_place if position.distance_to(sent_place) > SNAP_DISTANCE else position.lerp(sent_place, share)
		position.y = around.height(position)
		rotation.y = lerp_angle(rotation.y, sent_turn, share)
	_body.pace = 0.0 if is_dead() else sent_pace
	_body.dead = is_dead()
	_body.biting = is_biting
	_body.head_down = mood == Mood.GRAZE and sent_pace < 0.2 and sin(Time.get_ticks_msec() * 0.0004 + get_index() * 1.7) > -0.3
	var half := -global_basis.z * data.shape.body_length / 2.0
	_body.tilt = atan2(around.height(global_position + half) - around.height(global_position - half), data.shape.body_length)


func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return
	_mood_left -= delta
	_resting_left -= delta
	if is_dead():
		if _mood_left <= 0.0:
			queue_free()
		return
	_until_sense -= delta
	if _until_sense <= 0.0:
		_until_sense += SENSE_EVERY
		_look_around()
	match mood:
		Mood.GRAZE:
			if _mood_left <= 0.0:
				_roam()
		Mood.ROAM:
			_walk()
		Mood.WATCH:
			_mover.go(_other.place - global_position, 0.0)
			if _mood_left <= 0.0 or _unnoticed_for > FORGET_AFTER:
				_graze()
		Mood.FLEE:
			_run_away(delta)
		Mood.HUNT:
			_chase()
	sent_place = position
	sent_turn = rotation.y
	sent_pace = _mover.pace
	is_biting = _bite.is_winding_up()


# --- Noticing others ------------------------------------------------------------------

func _look_around() -> void:
	var all: Array[SenseTarget] = targets.call()
	_unnoticed_for += SENSE_EVERY
	if _other != null:
		_follow(all)
	if mood == Mood.FLEE and _is_weak():
		return
	var threat := _senses.nearest(all, data.fears)
	if threat != null:
		_notice_threat(threat)
	elif mood != Mood.HUNT and mood != Mood.FLEE and _resting_left <= 0.0:
		var prey := _senses.nearest(all, data.hunts)
		if prey != null:
			_hunt(prey)
			herd.called.emit(prey)


## Keeps up with where the other one is, for as long as it can be noticed.
func _follow(all: Array[SenseTarget]) -> void:
	var now := _find(all, _other)
	if now == null:
		# Dead, or gone.
		_unnoticed_for = INF
	elif _senses.notices(now):
		_other = now
		_unnoticed_for = 0.0


func _find(all: Array[SenseTarget], who: SenseTarget) -> SenseTarget:
	for target in all:
		if target.kind == who.kind and target.id == who.id:
			return target
	return null


func _notice_threat(threat: SenseTarget) -> void:
	var away := global_position.distance_to(threat.place)
	if away < data.flee_distance or mood == Mood.FLEE:
		if mood != Mood.FLEE:
			herd.alarmed.emit(threat)
		_flee(threat)
	elif mood != Mood.WATCH:
		_other = threat
		_unnoticed_for = 0.0
		_change_mood(Mood.WATCH, randf_range(4.0, 9.0))


func _on_alarmed(threat: SenseTarget) -> void:
	if not is_dead() and mood != Mood.FLEE:
		_flee(threat)


func _on_called(prey: SenseTarget) -> void:
	if not is_dead() and mood != Mood.HUNT and mood != Mood.FLEE and _resting_left <= 0.0:
		_hunt(prey)


# --- What it does ---------------------------------------------------------------------

func _change_mood(to: Mood, seconds: float) -> void:
	mood = to
	_mood_left = seconds
	_mover.stop()


func _graze() -> void:
	_other = null
	_change_mood(Mood.GRAZE, randf_range(4.0, 14.0))


func _roam() -> void:
	_change_mood(Mood.ROAM, LONGEST_WALK)
	# The herd slowly moves on.
	herd.home += Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(-4.0, 4.0))
	var away := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf() * data.roam_range
	_goal = herd.home + away


func _walk() -> void:
	var way := _goal - global_position
	way.y = 0.0
	if way.length() < 1.5 or _mood_left <= 0.0 or _mover.is_stuck:
		_graze()
		return
	_mover.go(way.normalized() + _room(), data.walk_speed)


func _flee(threat: SenseTarget) -> void:
	_other = threat
	_unnoticed_for = 0.0
	_bite.cancel()
	if mood != Mood.FLEE:
		_change_mood(Mood.FLEE, INF)


func _run_away(delta: float) -> void:
	var away := global_position - _other.place
	away.y = 0.0
	if away.length() > data.safe_distance or _unnoticed_for > FORGET_AFTER:
		herd.home = global_position
		_graze()
		return
	_dodge += delta * 5.0
	var way := away.normalized().rotated(Vector3.UP, sin(_dodge) * deg_to_rad(data.zigzag))
	_mover.go(way + _room(), data.run_speed)


func _hunt(prey: SenseTarget) -> void:
	_other = prey
	_unnoticed_for = 0.0
	_change_mood(Mood.HUNT, data.chase_seconds)


func _chase() -> void:
	if _mood_left <= 0.0 or _unnoticed_for > FORGET_AFTER:
		_resting_left = data.rest_seconds
		herd.home = global_position
		_graze()
		return
	var way := _other.place - global_position
	way.y = 0.0
	if way.length() < data.bite_reach * 0.8:
		_mover.go(way, 0.0)
		if (-global_basis.z).angle_to(way) < 0.6:
			_bite.start()
	else:
		_mover.go(way.normalized() + _room(), data.run_speed)


## Keeps the herd from walking through each other.
func _room() -> Vector3:
	return herd.push_apart(self, data.shape.body_length * 1.8)


func _is_weak() -> bool:
	return life.health < life.most * data.flees_below


func _on_bite_landed() -> void:
	if mood != Mood.HUNT:
		return
	# Where the prey is now, because it may have jumped away since it was last noticed.
	var there := _find(targets.call(), _other)
	if there == null or global_position.distance_to(there.place) > data.bite_reach * 1.2:
		return
	# Every bite that lands keeps it going.
	_mood_left = data.chase_seconds
	bit.emit(_other, _bite.damage)


func _on_hurt(_amount: float, by: SenseTarget) -> void:
	if by == null or life.is_dead():
		return
	if data.hunts.is_empty() or _is_weak():
		_flee(by)
		if data.hunts.is_empty():
			herd.alarmed.emit(by)
	else:
		_hunt(by)
		herd.called.emit(by)


func _on_died(_by: SenseTarget) -> void:
	_bite.cancel()
	_change_mood(Mood.DEAD, GONE_AFTER)
	_mover.set_physics_process(false)
	sent_pace = 0.0
	is_biting = false
