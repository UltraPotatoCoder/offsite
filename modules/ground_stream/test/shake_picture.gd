extends Node3D
## Measures shaking in the real picture. The bike, rider and camera glide along without any
## ground, so with exact numbers every picture would be the same. Whatever moves between the
## pictures is shaking, from the scripts and from the graphics card together.

const PLACES: Array[float] = [300.0, 4100.0, 7900.0, 15500.0]
const SETTLE := 90
const PICTURES := 40
const WAY := Vector3(0.4137, 0.0113, 0.2891) # a frame, about 30 m/s
const BOX := Vector2i(260, 200)

var _bike: Motorcycle
var _player: CapsulePlayer
var _at := Vector3.ZERO
var _going := false
var _turn := Basis(Vector3.UP, atan2(-WAY.x, -WAY.z)) * Basis(Vector3.BACK, 0.12)
var _walking := false


func _ready() -> void:
	process_priority = -1000
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	get_window().borderless = true
	get_window().size = Vector2i(1920, 1080)
	get_window().position = Vector2i.ZERO
	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.background_mode = Environment.BG_COLOR
	surroundings.environment.background_color = Color(0.5, 0.55, 0.6)
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color.WHITE
	add_child(surroundings)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0.0)
	add_child(sun)
	_bike = preload("res://modules/motorcycle/motorcycle.tscn").instantiate()
	add_child(_bike)
	_bike.set_physics_process(false)
	_player = preload("res://modules/player/capsule_player.tscn").instantiate()
	_player.name = "1"
	add_child(_player)
	_player.set_physics_process(false)
	_run()


func _process(_delta: float) -> void:
	if not _going:
		return
	_at += WAY
	_bike.global_transform = Transform3D(_turn, _at)
	_bike._previous = _bike.global_transform
	_bike._yaw = _turn.get_euler().y


func _run() -> void:
	await get_tree().process_frame
	_bike.ask_to_ride()
	await get_tree().process_frame
	var camera: PlayerCamera = _player.get_node("CameraPivot")
	for look: Array in [["first person, looking at the hands", 3, -1.0], ["first person, looking ahead", 3, -0.25], ["third person", 0, -0.2]]:
		for away in PLACES:
			_at = Vector3(away, 60.0, away)
			_going = true
			for i in SETTLE:
				camera.view = look[1]
				camera.rotation.x = look[2]
				camera._seconds_since_look = 0.0
				camera._yaw = _turn.get_euler().y
				await get_tree().process_frame
			var shots: Array[Image] = []
			var eye := get_viewport().get_camera_3d()
			var limbs: Dictionary = _player.get_node("Survivor")._limbs
			var spots := { "left hand": Vector2.ZERO, "dashboard": Vector2.ZERO }
			for i in PICTURES:
				camera.rotation.x = look[2]
				camera._seconds_since_look = 0.0
				await RenderingServer.frame_post_draw
				spots["left hand"] = eye.unproject_position(limbs["HandLeft"].global_position) * 1080.0 / get_viewport().get_visible_rect().size.y
				spots["dashboard"] = eye.unproject_position(_bike._screen.global_position) * 1080.0 / get_viewport().get_visible_rect().size.y
				var shot := get_viewport().get_texture().get_image()
				shot.convert(Image.FORMAT_L8)
				shots.append(shot)
				await get_tree().process_frame
			for spot: String in spots:
				var corner := Vector2i(spots[spot]) - BOX / 2
				if corner.x < 4 or corner.y < 4 or corner.x + BOX.x > 1916 or corner.y + BOX.y > 1076:
					# Not in the picture: take the nearest part that is.
					if Rect2(-60, -60, 2040, 1200).has_point(spots[spot]):
						corner = corner.clamp(Vector2i(4, 4), Vector2i(1916, 1076) - BOX)
					else:
						print("  %-36s %6.0f m: %-10s not in the picture" % [look[0], away, spot])
						continue
				if away == PLACES[0]:
					print("  measured around ", corner + BOX / 2, ", it is at ", spots[spot])
				var moves := _shifts(shots, corner)
				var total := 0.0
				var most := 0.0
				var step := 0.0
				for i in moves.size():
					total += moves[i].length_squared()
					most = maxf(most, moves[i].length())
					if i > 0:
						step += (moves[i] - moves[i - 1]).length_squared()
				print("SHAKE %-36s %6.0f m: %-10s %.2f pixels, most %.2f, from one picture to the next %.2f" % [look[0], away, spot, sqrt(total / moves.size()), most, sqrt(step / (moves.size() - 1))])
			if away == PLACES[-1]:
				get_viewport().get_texture().get_image().save_png("res://modules/ground_stream/results/shake_%s.png" % (look[0] as String).replace(" ", "_").replace(",", ""))
	get_tree().quit()


## How far each picture is moved against the average of all, in pixels.
func _shifts(shots: Array[Image], corner: Vector2i) -> Array[Vector2]:
	var parts: Array[PackedByteArray] = []
	for shot in shots:
		parts.append(shot.get_region(Rect2i(corner, BOX)).get_data())
	var mean := PackedFloat32Array()
	mean.resize(BOX.x * BOX.y)
	for part in parts:
		for i in mean.size():
			mean[i] += part[i]
	for i in mean.size():
		mean[i] /= parts.size()
	var points := PackedInt32Array()
	var slopes := PackedVector2Array()
	var xx := 0.0
	var xy := 0.0
	var yy := 0.0
	for y in range(1, BOX.y - 1):
		for x in range(1, BOX.x - 1):
			var i := y * BOX.x + x
			var slope := Vector2(mean[i + 1] - mean[i - 1], mean[i + BOX.x] - mean[i - BOX.x]) / 2.0
			if slope.length_squared() < 9.0:
				continue
			points.append(i)
			slopes.append(slope)
			xx += slope.x * slope.x
			xy += slope.x * slope.y
			yy += slope.y * slope.y
	var moves: Array[Vector2] = []
	var all := maxf(xx * yy - xy * xy, 0.001)
	for part in parts:
		var tx := 0.0
		var ty := 0.0
		for k in points.size():
			var off := mean[points[k]] - part[points[k]]
			tx += off * slopes[k].x
			ty += off * slopes[k].y
		moves.append(Vector2(yy * tx - xy * ty, xx * ty - xy * tx) / all)
	return moves
