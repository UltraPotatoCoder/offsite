extends Node3D
## Press F6 here to try the animals without the rest of the game. 1, 2 and 3 bring deer,
## rabbits and wolves. Left click hurts the animal in front of you.

const HIT := 25.0
const HIT_DISTANCE := 60.0
const LAND := preload("res://modules/animals/test/animal_land.gd")

var _bites := 0
var _last_place := Vector3.ZERO
var _speed := 0.0

@onready var _player: CapsulePlayer = $Player
@onready var _wildlife: Wildlife = $Wildlife
@onready var _text: Label = $Screen/Text


func _ready() -> void:
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color("6f8a45")
	grass.roughness = 1.0
	LAND.add_ground(self, grass)
	LAND.add_wall(self)
	$Water.position = Vector3(LAND.LAKE.x, LAND.WATER_LEVEL, LAND.LAKE.y)
	CapsulePlayer.water_height = LAND.water
	_player.position.y = LAND.height(_player.position) + 0.1
	_wildlife.around.ground_height = LAND.height
	_wildlife.around.water_height = LAND.water
	_wildlife.players = _players
	_wildlife.player_bitten.connect(func(_peer_id: int, _damage: float, _from: Vector3) -> void: _bites += 1)
	_wildlife.add_group(Vector3(0.0, 0.0, -55.0), 0)
	_wildlife.add_group(Vector3(18.0, 0.0, -22.0), 1)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if captured else Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_hit()
	elif event is InputEventKey and event.pressed and not event.echo:
		var kind: int = event.physical_keycode - KEY_1
		if kind >= 0 and kind < _wildlife.kinds.size():
			_wildlife.add_group(_player.position - _player.basis.z * 40.0, kind)


func _physics_process(delta: float) -> void:
	_speed = lerpf(_speed, _player.position.distance_to(_last_place) / delta, 0.2)
	_last_place = _player.position
	_text.text = "1 deer   2 rabbits   3 wolves   left click hurts the animal you look at\nBitten %d times" % _bites


func _players() -> Array[SenseTarget]:
	# Running is heard from further away than walking, and crouching hardly at all.
	return [SenseTarget.new(&"player", 1, _player.global_position, 2.0 + _speed * 4.0)]


func _hit() -> void:
	var camera := get_viewport().get_camera_3d()
	var best: Animal = null
	var closest := 0.08
	for animal: Animal in $Wildlife/Animals.get_children():
		var way := animal.global_position + Vector3.UP * 0.5 - camera.global_position
		var off := (-camera.global_basis.z).angle_to(way)
		if off < closest and way.length() < HIT_DISTANCE and not animal.is_dead():
			closest = off
			best = animal
	if best != null:
		best.life.hurt(HIT, _players()[0])
