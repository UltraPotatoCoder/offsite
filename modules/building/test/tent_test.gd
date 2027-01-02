extends Node3D
## Press F6 here to try the tent without the rest of the game: flat ground, a gentle slope, a
## steep one, a pool to drink from, and a bike to pack the tent onto. The tent is in your
## backpack, which Tab opens. Nothing is saved.

const WATER_LEVEL := -0.25
## The pool: x, z, width and length.
const POOL := Rect2(8.0, -16.0, 12.0, 14.0)

var _wake_up_at := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, 0.0))

@onready var _player: CapsulePlayer = $Player
@onready var _bike: Motorcycle = $Motorcycle
@onready var _inventories: Inventories = $Inventories
@onready var _placed: PlacedThings = $PlacedThings
@onready var _fade: FadeScreen = $FadeScreen


## In the game the level does all of this. See game/level.gd.
func _ready() -> void:
	var bags: BikeBags = preload("res://modules/inventory/bike_bags.tscn").instantiate()
	_bike.attach(bags)
	_inventories.player_of = _player_of
	_inventories.add_bike(_bike.name, bags, _bike.add_fuel)
	_inventories.refusal = _player.refusal
	_inventories.used.connect(_player.use)
	_inventories.placing_asked.connect(_placed.start_placing)
	_player.wants_to_fill_bottles.connect(_inventories.fill_bottles)
	_placed.player_of = _player_of
	_placed.take_item = _inventories.take_to_place
	_placed.pack_item = _inventories.pack_up
	_placed.water_height = _water_height
	_placed.put_down.connect(func(thing: PlacedThing) -> void: _wake_up_at = thing.wake_up_place())
	_placed.slept_in.connect(func(_bed: PlacedThing) -> void:
		_fade.cover("You sleep", 2.0, func() -> void:
			_player.sleep(900.0)
			_wake_up()))
	Events.player_died.connect(func(_peer_id: int) -> void:
		_inventories.drop_backpack(_player.global_position)
		_fade.cover("You died", 2.0, func() -> void:
			_player.wake_up()
			_wake_up(), 1.5))
	CapsulePlayer.water_height = _water_height
	Motorcycle.water_height = _water_height
	# Gives the player a backpack.
	Events.session_started.emit(true)
	for item: StringName in [&"small_tent", &"empty_bottle", &"wood", &"matches", &"canned_food"]:
		_inventories.give(1, item, 2 if item == &"empty_bottle" else 1)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if captured else Input.MOUSE_MODE_CAPTURED


func _player_of(_peer_id: int) -> Node3D:
	return _player


func _wake_up() -> void:
	_player.look_towards(_wake_up_at.basis.get_euler().y)
	_player.position = _wake_up_at.origin


func _water_height(place: Vector3) -> float:
	return WATER_LEVEL if POOL.has_point(Vector2(place.x, place.z)) else -INF
