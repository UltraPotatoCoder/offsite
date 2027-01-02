class_name Climate
extends Node3D
## Day and night: the clock, the sun and moon, the sky and the haze.
## The host's clock is the real one, and everybody else follows it.

const DAY_MINUTES := 48.0 # real minutes for a whole day
const START_HOUR := 9.0
const SEND_EVERY := 5.0
const SUNRISE := 6.0
const SUNSET := 20.0

## The look at each height of the sun, from deep night to high noon. In between it blends.
const LOOKS: Array[Dictionary] = [
	{
		"height": -0.22, "haze": 0.00022, "top": Color("0b1330"), "middle": Color("16224a"), "horizon": Color("26365c"),
		"glow": Color("3a4a78"), "glow_strength": 0.1, "light": Color("8fa8d8"), "energy": 0.0,
		"fog": Color("1b2745"), "ambient": 0.55, "cloud_light": Color("2c3a5e"), "cloud_shade": Color("1c2747"), "night": 1.0,
	},
	{
		"height": -0.05, "haze": 0.00030, "top": Color("2a3a6b"), "middle": Color("6a5a86"), "horizon": Color("d08a72"),
		"glow": Color("ff8a4c"), "glow_strength": 0.7, "light": Color("ff8a50"), "energy": 0.0,
		"fog": Color("7d6678"), "ambient": 0.6, "cloud_light": Color("d98a78"), "cloud_shade": Color("5c5480"), "night": 0.35,
	},
	{
		"height": 0.10, "haze": 0.00034, "top": Color("7a7ba3"), "middle": Color("e8925f"), "horizon": Color("ff9f4c"),
		"glow": Color("ff8a3c"), "glow_strength": 1.0, "light": Color("ff9d52"), "energy": 1.7,
		"fog": Color("d08f78"), "ambient": 0.75, "cloud_light": Color("ffd9ae"), "cloud_shade": Color("c08a88"), "night": 0.0,
	},
	{
		"height": 0.34, "haze": 0.00020, "top": Color("3f7cc4"), "middle": Color("8dbde0"), "horizon": Color("d5e2e4"),
		"glow": Color("ffe0a8"), "glow_strength": 0.45, "light": Color("ffe3b8"), "energy": 1.75,
		"fog": Color("b4cddb"), "ambient": 0.9, "cloud_light": Color("fff8ea"), "cloud_shade": Color("a9bdd2"), "night": 0.0,
	},
	{
		"height": 0.80, "haze": 0.00015, "top": Color("2f73c6"), "middle": Color("74b2e6"), "horizon": Color("c4dfee"),
		"glow": Color("fff0cc"), "glow_strength": 0.25, "light": Color("fff3dc"), "energy": 1.9,
		"fog": Color("a9cbe2"), "ambient": 1.0, "cloud_light": Color("ffffff"), "cloud_shade": Color("b4c8dc"), "night": 0.0,
	},
]

## The time of day, 0 to 24.
var hour := START_HOUR
## How many days have passed in this world, with a fraction. Moving the time in the test menu
## does not change it. Only the host's is right, because the others start later.
var days := 0.0

var _since_sent := 0.0
var _shown_hour := -100.0

@onready var _sun: DirectionalLight3D = $Sun
@onready var _moon: DirectionalLight3D = $Moon
@onready var _environment: Environment = $WorldEnvironment.environment
@onready var _sky: ShaderMaterial = _environment.sky.sky_material


func _ready() -> void:
	TestMenu.add_slider(self, "Climate", "Time of day", 0.0, 24.0, func() -> float: return hour, _ask_for_hour)
	Events.player_joined.connect(func(peer_id: int) -> void:
		if multiplayer.is_server():
			_set_hour.rpc_id(peer_id, hour))
	SaveGame.register_section(&"climate", _to_values, _from_values)
	_show_hour()


func _exit_tree() -> void:
	SaveGame.unregister_section(&"climate")


func _process(delta: float) -> void:
	days += delta / (DAY_MINUTES * 60.0)
	hour = fposmod(hour + delta * 24.0 / (DAY_MINUTES * 60.0), 24.0)
	# The sky is only redrawn when the sun has moved enough to see.
	if absf(hour - _shown_hour) > 0.004:
		_show_hour()
	_since_sent += delta
	if _since_sent > SEND_EVERY:
		_since_sent = 0.0
		if multiplayer.is_server():
			_set_hour.rpc(hour)


## Moves the clock on for everybody, because somebody sleeps. Only for the host.
func pass_hours(hours: float) -> void:
	days += hours / 24.0
	_set_hour.rpc(fposmod(hour + hours, 24.0))


## Which way the sun is from here. East in the morning, high in the south at noon.
func sun_direction(at_hour: float) -> Vector3:
	var day := (at_hour - SUNRISE) / (SUNSET - SUNRISE)
	var angle := day * PI
	if day < 0.0 or day > 1.0:
		var after := fposmod(at_hour - SUNSET, 24.0) / (24.0 - (SUNSET - SUNRISE))
		angle = PI + after * PI
	return Vector3(cos(angle), sin(angle) * 0.86, sin(angle) * 0.5).normalized()


func _to_values() -> Dictionary:
	return { "hour": hour, "days": days }


func _from_values(values: Dictionary) -> void:
	hour = values.get("hour", hour)
	days = values.get("days", days)


func _ask_for_hour(value: float) -> void:
	_request_hour.rpc_id(1, value)


## Any player may move the slider in the test menu, but the host's clock changes.
@rpc("any_peer", "call_local", "reliable")
func _request_hour(value: float) -> void:
	if multiplayer.is_server() and OS.is_debug_build():
		_set_hour.rpc(clampf(value, 0.0, 23.999))


@rpc("authority", "call_local", "reliable")
func _set_hour(value: float) -> void:
	hour = value


func _show_hour() -> void:
	_shown_hour = hour
	var way := sun_direction(hour)
	var look := _look_at(way.y)
	_sun.basis = Basis.looking_at(-way, Vector3.UP)
	_sun.light_color = look["light"]
	_sun.light_energy = look["energy"] * smoothstep(-0.02, 0.06, way.y)
	_sun.visible = way.y > -0.02
	_moon.basis = Basis.looking_at(way, Vector3.UP)
	_moon.light_energy = 0.32 * smoothstep(0.02, 0.2, -way.y)
	_moon.visible = way.y < -0.02

	for colour: String in ["top", "middle", "horizon", "glow", "glow_strength", "cloud_light", "cloud_shade", "night"]:
		_sky.set_shader_parameter(colour, look[colour])
	_sky.set_shader_parameter("sun_way", way)
	_sky.set_shader_parameter("moon_way", -way)
	_sky.set_shader_parameter("drift", hour * 0.02)
	_environment.fog_light_color = look["fog"]
	_environment.fog_density = look["haze"]
	_environment.fog_sun_scatter = 0.10 * float(look["glow_strength"])
	_environment.ambient_light_energy = look["ambient"]
	_environment.volumetric_fog_albedo = Color(look["fog"]).lightened(0.3)


func _look_at(height: float) -> Dictionary:
	if height <= LOOKS[0]["height"]:
		return LOOKS[0]
	for i in range(1, LOOKS.size()):
		if height < LOOKS[i]["height"]:
			var a := LOOKS[i - 1]
			var b := LOOKS[i]
			var part := inverse_lerp(a["height"], b["height"], height)
			var mixed := {}
			for key: String in a:
				mixed[key] = lerp(a[key], b[key], part)
			return mixed
	return LOOKS[-1]
