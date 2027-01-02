extends "res://modules/art/mesh_kit.gd"
## What the parts in parts/ are drawn with. Everything is measured from the part itself, and
## the bake (or the picture in the editor) puts it in its place.

const LETTERS := preload("res://modules/places/kit/letters.gd")
const GLASS := Color("35505a")
const DARK := Color("2b2c2d")
const STEEL := Color("747673")
const RUST := Color("8a4630")
const TYRE := Color("2c2c2b")
const WOOD := Color("86694a")
const CONCRETE := Color("8d897d")
const BRICK := Color("94543c")

## The part being drawn: where it is, and the choices made for it in the inspector.
var at := Transform3D.IDENTITY
var size := Vector3.ZERO
var variant := 0
var text := ""
var palette: BuildingPalette
## The colour chosen for this one part, see-through when it follows the palette.
var own_colour := Color.TRANSPARENT
## Solid shapes: { "shape": Shape3D, "place": Transform3D }.
var solids: Array[Dictionary] = []

var _detail := false
var _detail_parts: Dictionary[String, Dictionary] = {}


## Starts a part. Zero in "wanted" means the usual size.
func start(part: BuildingPart, place: Transform3D, colours: BuildingPalette, random_seed: int) -> void:
	at = place
	size = part.size
	variant = part.variant
	text = part.text
	own_colour = part.colour
	palette = colours
	random.seed = random_seed
	details(false)


## The usual size of this part, for every side that was left at 0 in the inspector.
func usual(x: float, y := 0.0, z := 0.0) -> Vector3:
	size = Vector3(size.x if size.x > 0.0 else x, size.y if size.y > 0.0 else y, size.z if size.z > 0.0 else z)
	return size


## The part's own colour if it has one, or else this one.
func main(colour: Color) -> Color:
	return own_colour if own_colour.a > 0.0 else colour


## Small things come after details(true). They have a mesh of their own that is gone a short
## distance away, and the far model leaves them out.
func details(on: bool) -> void:
	if on != _detail:
		var other := _detail_parts
		_detail_parts = _parts
		_parts = other
		_detail = on


func is_skipped() -> bool:
	return simple and _detail


## The mesh of the small things. Call after the last part.
func build_details(materials: Dictionary[String, Material]) -> ArrayMesh:
	details(true)
	var mesh := build(materials)
	details(false)
	return mesh


func triangle(part: String, a: Vector3, b: Vector3, c: Vector3, colour: Color,
		uvs := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]), normals := PackedVector3Array()) -> void:
	if not is_skipped():
		super(part, a, b, c, colour, uvs, normals)


static func spot(place: Vector3, turn := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), place)


## A box around "place". "turn" is in radians.
func add_box(part: String, place: Vector3, box_size: Vector3, colour: Color, bevel := 0.03, turn := Vector3.ZERO) -> void:
	if is_skipped():
		return
	# From far away nobody sees thin things.
	if simple and box_size.x + box_size.y + box_size.z - maxf(box_size.x, maxf(box_size.y, box_size.z)) < 0.2:
		return
	box(part, at * spot(place, turn), box_size, colour, bevel)


## A box you can also stand on or bump into.
func add_solid_box(part: String, place: Vector3, box_size: Vector3, colour: Color, bevel := 0.03, turn := Vector3.ZERO) -> void:
	add_box(part, place, box_size, colour, bevel, turn)
	add_solid(place, box_size, turn)


func add_solid(place: Vector3, box_size: Vector3, turn := Vector3.ZERO) -> void:
	var shape := BoxShape3D.new()
	shape.size = box_size
	solids.append({ "shape": shape, "place": at * spot(place, turn) })


func add_solid_post(place: Vector3, radius: float, height: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	solids.append({ "shape": shape, "place": at * spot(place + Vector3.UP * height / 2.0) })


## Something round with flat sides. "profile" has a radius (x) and a height (y) for each ring, from the bottom up.
func add_round(part: String, place: Transform3D, profile: PackedVector2Array, colour: Color, sides := 10) -> void:
	if is_skipped():
		return
	if simple:
		var widest := 0.0
		for ring_at in profile:
			widest = maxf(widest, ring_at.x)
		if widest < 0.07:
			return
		sides = clampi(sides / 2, 4, 6)
	place = at * place
	var ring := func(i: int, k: int) -> Vector3:
		var angle := TAU * (k + 0.5) / sides
		return place * Vector3(cos(angle) * profile[i].x, profile[i].y, sin(angle) * profile[i].x)
	var last := profile.size() - 1
	for k in sides:
		for i in last:
			quad(part, ring.call(i, k + 1), ring.call(i + 1, k + 1), ring.call(i + 1, k), ring.call(i, k), colour)
		if profile[last].x > 0.001:
			triangle(part, place * Vector3(0, profile[last].y, 0), ring.call(last, k), ring.call(last, k + 1), colour.lightened(0.06))
		if profile[0].x > 0.001:
			triangle(part, place * Vector3(0, profile[0].y, 0), ring.call(0, k + 1), ring.call(0, k), colour)


## A round bar from one point to another.
func add_bar(part: String, from: Vector3, to: Vector3, radius: float, colour: Color, sides := 6, end_radius := -1.0) -> void:
	var up := (to - from).normalized()
	var side := Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK
	var other := side.cross(up).normalized()
	side = up.cross(other)
	add_round(part, Transform3D(Basis(side, up, other), from),
			PackedVector2Array([Vector2(radius, 0), Vector2(radius if end_radius < 0.0 else end_radius, from.distance_to(to))]), colour, sides)


## A hanging cable or a bent hose along points.
func add_line(part: String, points: PackedVector3Array, radius: float, colour: Color, sides := 5) -> void:
	for i in points.size() - 1:
		add_bar(part, points[i], points[i + 1], radius, colour, sides)


## A cable that sags between two points.
func add_cable(from: Vector3, to: Vector3, sag: float, radius := 0.015, colour := DARK) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in 9:
		var t := i / 8.0
		points.append(from.lerp(to, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
	add_line("metal", points, radius, colour, 3)
	return points


## A flat shape on the ground or on a wall: points go round clockwise when seen from the front.
func add_flat(part: String, points: PackedVector3Array, colour: Color) -> void:
	for i in range(1, points.size() - 1):
		triangle(part, at * points[0], at * points[i], at * points[i + 1], colour)


## An uneven round stain that faces up.
func add_stain(part: String, middle: Vector3, radius: Vector2, colour: Color) -> void:
	var points := PackedVector3Array()
	for i in 9:
		var angle := TAU * i / 9.0
		var far := random.randf_range(0.7, 1.1)
		points.append(middle + Vector3(cos(angle) * radius.x * far, 0, sin(angle) * radius.y * far))
	add_flat(part, points, colour)


## Block letters standing on "place" and facing +z, with their middle at the middle of the line.
func add_text(part: String, place: Transform3D, line: String, height: float, colour: Color, thick := 0.1) -> float:
	var unit := height / 5.0
	var wide := 0.0
	for letter in line:
		wide += LETTERS.width(letter) + 0.75
	wide -= 0.75
	var left := -wide / 2.0
	for letter in line:
		for stroke: PackedVector2Array in LETTERS.strokes(letter):
			var a := stroke[0]
			var b := stroke[1]
			var middle := (a + b) / 2.0
			var long := a.distance_to(b) + (0.84 if is_equal_approx(a.x, b.x) or is_equal_approx(a.y, b.y) else 0.5)
			var tilt := (b - a).angle()
			if not is_skipped():
				box(part, at * place * spot(Vector3((left + middle.x) * unit, middle.y * unit, thick / 2.0), Vector3(0, 0, tilt)),
						Vector3(long * unit, 0.84 * unit, thick), colour, minf(0.02, height * 0.03))
		left += LETTERS.width(letter) + 0.75
	return wide * unit


## Ivy along an edge of the part. "out" points away from the wall.
func add_ivy(from: Vector3, to: Vector3, out: Vector3, longest: float, thickness := 1.0) -> void:
	if not is_skipped():
		ivy(at * from, at * to, (at.basis * out).normalized(), longest, thickness)


## Two crossed leaf pictures standing on the ground, such as grass.
func add_tuft(cell: Vector2i, place: Vector3, tall: float, tone := 1.0) -> void:
	if simple:
		return
	var turn := random.randf() * PI
	var colour := Color(tone, tone, tone)
	for i in 2:
		var side := Vector3.RIGHT.rotated(Vector3.UP, turn + i * PI / 2.0) * tall * 0.5
		card(cell, at * (place + Vector3.UP * tall * 0.47), at.basis * side, at.basis.y * tall * 0.5, colour, at * (place + Vector3.DOWN))
