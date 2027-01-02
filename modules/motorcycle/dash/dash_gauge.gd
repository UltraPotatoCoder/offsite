class_name DashGauge
extends Control
## Draws the round dial: an arc that fills up with speed, and blocks for the fuel below it.

const BACK := Color(0.08, 0.09, 0.1, 0.65)
const TRACK := Color(0.93, 0.92, 0.87, 0.16)
const LIGHT := Color(0.93, 0.92, 0.87)
const RED := Color(0.78, 0.24, 0.16)
const AMBER := Color(0.93, 0.62, 0.2)
## The speed at the end of the dial, in km/h, and where it starts to turn red.
const FULL_SPEED := 120.0
const RED_FROM := 90.0
## The dial runs from the lower left, over the top, to the lower right.
const START := deg_to_rad(150.0)
const SWEEP := deg_to_rad(240.0)
const BLOCKS := 10

var kmh := 0.0
var fuel := 1.0


static func fuel_colour(part: float) -> Color:
	if part <= 0.0:
		return RED
	return AMBER if part < BikeDash.LOW_FUEL else LIGHT


func _draw() -> void:
	var middle := size / 2.0
	var outer := minf(size.x, size.y) / 2.0
	var radius := outer - 16.0
	draw_circle(middle, outer, BACK)
	draw_arc(middle, radius, START, START + SWEEP, 48, TRACK, 12.0, true)
	var full := clampf(kmh / FULL_SPEED, 0.0, 1.0)
	if full > 0.005:
		var colour := LIGHT.lerp(RED, smoothstep(RED_FROM, FULL_SPEED, kmh))
		draw_arc(middle, radius, START, START + SWEEP * full, 48, colour, 12.0, true)
	# A mark every 20 km/h.
	for speed in range(0, int(FULL_SPEED) + 1, 20):
		var out := Vector2.from_angle(START + SWEEP * speed / FULL_SPEED)
		draw_line(middle + out * (radius - 15.0), middle + out * (radius - 9.0), LIGHT, 3.0, true)

	var block := Vector2(outer * 1.1 / BLOCKS, 12.0)
	var corner := middle + Vector2(-block.x * BLOCKS / 2.0, outer * 0.42)
	# The last block stays until the tank is really empty.
	var filled := ceili(fuel * BLOCKS)
	for i in BLOCKS:
		var place := Rect2(corner + Vector2(block.x * i + 1.5, 0.0), block - Vector2(3.0, 0.0))
		draw_rect(place, fuel_colour(fuel) if i < filled else TRACK)
