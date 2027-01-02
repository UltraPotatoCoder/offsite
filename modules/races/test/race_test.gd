extends Node3D
## Press F6 here to ride laps on a small track, without the rest of the game. F1 is not here,
## so B adds a made-up rider to the board and N clears it. Escape frees the mouse.

const Practice := preload("res://modules/races/test/practice_track.gd")

@onready var _races: RaceTracks = $RaceTracks


func _ready() -> void:
	_races.ground_height = func(place: Vector3) -> float: return Practice.height_at(place.x, place.z)
	_races.add_track("Practice", Practice.points(), Practice.HALF_WIDTH)
	Motorcycle.water_height = func(_place: Vector3) -> float: return -INF
	CapsulePlayer.water_height = Motorcycle.water_height
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if event.is_action_pressed("pause"):
		var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if captured else Input.MOUSE_MODE_CAPTURED
	elif key != null and key.pressed and not key.echo and key.keycode in [KEY_B, KEY_N]:
		var label := "Add a made-up time" if key.keycode == KEY_B else "Clear all lap times"
		for entry in TestMenu.buttons:
			if entry["label"] == label:
				(entry["action"] as Callable).call()
