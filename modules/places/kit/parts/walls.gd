extends RefCounted
## Walls stand on their middle and face +z. Put them on a grid of 2 m, with a corner where two
## of them meet. The usual wall is 4 m wide and 3.2 m high.

const Shapes := preload("res://modules/places/kit/shapes.gd")
const THICK := 0.24
const BAND := 0.75


## Kinds: 0 plain, 1 the plaster has come off in places, 2 brick.
static func wall(k: Shapes) -> void:
	k.usual(4.0, 3.2)
	_wall(k, [])


## Kinds: 0 whole, 1 broken, 2 boarded up, 3 empty. Depth sets the height of the window.
static func wall_window(k: Shapes) -> void:
	k.usual(4.0, 3.2, 1.45)
	var hole := Rect2(-k.size.x / 2.0 + 0.65, 0.95, k.size.x - 1.3, k.size.z)
	_wall(k, [hole])
	_window(k, hole, maxi(roundi(hole.size.x / 1.3), 1))


## Glass nearly down to the floor. Kinds as for wall_window.
static func wall_shop_window(k: Shapes) -> void:
	k.usual(4.0, 3.2)
	var hole := Rect2(-k.size.x / 2.0 + 0.22, 0.5, k.size.x - 0.44, minf(k.size.y - 1.05, 2.3))
	_wall(k, [hole])
	_window(k, hole, maxi(roundi(hole.size.x / 1.7), 1))


## Kinds: 0 the door hangs open, 1 no door, 2 shut for good, 3 two doors in a wide opening.
static func wall_door(k: Shapes) -> void:
	k.usual(2.0, 3.2)
	var wide := 2.2 if k.variant == 3 else 1.25
	var hole := Rect2(-wide / 2.0, 0.0, wide, 2.35)
	_wall(k, [hole])
	_frame(k, hole, k.palette.trim, 0.16, false)
	if k.variant == 1:
		return
	var half := wide / 2.0
	if k.variant == 2:
		_door(k, Vector3(-half, 0, 0), 0.0, wide)
		k.add_solid(Vector3(0, 1.17, 0), Vector3(wide, 2.35, 0.1))
	elif k.variant == 3:
		_door(k, Vector3(-half, 0, 0.1), -1.35, wide / 2.0)
		_door(k, Vector3(half, 0, 0.1), PI + 0.95, wide / 2.0)
	else:
		_door(k, Vector3(-half, 0, 0.1), -1.2, wide)


## Kinds: 0 rolled up, 1 stuck half-way, 2 shut, 3 bent and hanging.
static func wall_garage_door(k: Shapes) -> void:
	k.usual(5.0, 4.0)
	var wide := k.size.x - 1.0
	var high := k.size.y - 0.85
	_wall(k, [Rect2(-wide / 2.0, 0.0, wide, high)])
	var steel := k.palette.trim.lerp(Shapes.STEEL, 0.45)
	for side: float in [-1.0, 1.0]:
		k.add_box("metal", Vector3(side * (wide / 2.0 + 0.09), high / 2.0, 0.05), Vector3(0.2, high, 0.36), k.palette.accent, 0.03)
	k.add_box("metal", Vector3(0, high + 0.1, 0.05), Vector3(wide + 0.4, 0.24, 0.36), k.palette.accent, 0.03)
	# The roll behind the top edge.
	k.add_round("metal", Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(wide / 2.0, high - 0.05, -0.34)),
			PackedVector2Array([Vector2(0.26, 0), Vector2(0.26, wide)]), steel.darkened(0.15), 12)
	var bottom: float = [high - 0.35, 1.35, 0.0, 0.9][mini(k.variant, 3)]
	var slats := ceili((high - bottom) / 0.24)
	for i in slats:
		var y := high - (i + 0.5) * (high - bottom) / slats
		var turn := Vector3(0.10 if i % 2 else 0.0, 0, 0)
		if k.variant == 3:
			turn.z = 0.018 * maxi(i - slats / 2, 0)
		k.add_box("metal", Vector3(0, y, -0.06), Vector3(wide, (high - bottom) / slats - 0.012, 0.05), steel.darkened(0.03 * (i % 2)), 0.012, turn)
	k.add_box("metal", Vector3(0, bottom + 0.04, -0.05), Vector3(wide, 0.1, 0.1), Shapes.RUST, 0.02, Vector3(0, 0, 0.018 * (slats / 2) if k.variant == 3 else 0.0))
	if high - bottom > 0.5:
		k.add_solid(Vector3(0, (high + bottom) / 2.0, -0.06), Vector3(wide, high - bottom, 0.12))


## A thinner wall for inside. Kinds: 0 whole, 1 with a doorway, 2 with a wide opening, 3 up to the waist.
static func inner_wall(k: Shapes) -> void:
	k.usual(4.0, 3.2)
	var colour := k.main(k.palette.inside)
	var holes: Array[Rect2] = []
	if k.variant == 1:
		holes = [Rect2(-0.6, 0, 1.2, 2.3)]
	elif k.variant == 2:
		holes = [Rect2(-k.size.x / 2.0 + 0.5, 0, k.size.x - 1.0, 2.5)]
	elif k.variant == 3:
		k.size.y = 1.1
	_slice(k, holes, 0.0, k.size.y, 0.14, colour)
	_solids(k, holes, 0.14)
	if k.variant == 3:
		k.add_box("wood", Vector3(0, 1.13, 0), Vector3(k.size.x, 0.07, 0.24), Shapes.WOOD, 0.02)
	elif k.variant == 1:
		_frame(k, holes[0], k.palette.trim.darkened(0.15), 0.05, false)


## The post where two walls meet. Kinds: 0 square, 1 round.
static func corner(k: Shapes) -> void:
	k.usual(0.44, 3.2, 0.44)
	var colour := k.main(k.palette.trim)
	if k.variant == 1:
		k.add_round("concrete", Transform3D.IDENTITY, PackedVector2Array([Vector2(k.size.x / 2.0 + 0.06, 0), Vector2(k.size.x / 2.0 + 0.06, 0.4), Vector2(k.size.x / 2.0, 0.46), Vector2(k.size.x / 2.0, k.size.y)]), colour, 14)
	else:
		k.add_box("concrete", Vector3(0, k.size.y / 2.0, 0), k.size, colour, 0.05)
		k.add_box("concrete", Vector3(0, 0.2, 0), Vector3(k.size.x + 0.12, 0.4, k.size.z + 0.12), colour.darkened(0.12), 0.05)
	k.add_solid(Vector3(0, k.size.y / 2.0, 0), k.size)


## The low wall that a falling building leaves behind, with its bricks around it.
static func wall_ruin(k: Shapes) -> void:
	k.usual(4.0, 2.6)
	var columns := int(k.size.x / 0.5)
	for i in columns:
		var t := (i + 0.5) / columns
		var high := k.size.y * (1.0 - 0.75 * t) * k.random.randf_range(0.85, 1.05)
		var x := -k.size.x / 2.0 + (i + 0.5) * k.size.x / columns
		k.add_box("concrete", Vector3(x, high / 2.0, 0), Vector3(k.size.x / columns, high, THICK), k.main(k.palette.wall), 0.0)
		k.add_box("concrete", Vector3(x, high, 0), Vector3(k.size.x / columns - 0.06, 0.16, THICK + 0.04), Shapes.BRICK, 0.02, Vector3(0, 0, k.random.randf_range(-0.2, 0.1)))
	k.add_solid(Vector3(-k.size.x * 0.25, k.size.y * 0.35, 0), Vector3(k.size.x / 2.0, k.size.y * 0.7, THICK))
	k.add_solid(Vector3(k.size.x * 0.25, k.size.y * 0.18, 0), Vector3(k.size.x / 2.0, k.size.y * 0.36, THICK))
	_rubble(k, 12, Vector3(k.size.x * 0.3, 0, 0.5), 0.9)


## Loose bricks and lumps in a heap.
static func rubble(k: Shapes) -> void:
	k.usual(2.0, 0.5, 1.4)
	_rubble(k, 22, Vector3.ZERO, k.size.x / 2.0)


# ---------------------------------------------------------------- what they are made of

static func _wall(k: Shapes, holes: Array[Rect2]) -> void:
	var p := k.palette
	var colour := k.main(p.wall)
	var is_brick := k.variant == 2 and holes.is_empty()
	if is_brick:
		colour = k.main(Shapes.BRICK)
	_slice(k, holes, 0.0, BAND, THICK + 0.05, p.wall_low)
	_slice(k, holes, BAND, BAND + 0.1, THICK + 0.1, p.trim)
	_slice(k, holes, BAND + 0.1, k.size.y - 0.24, THICK, colour)
	_slice(k, holes, k.size.y - 0.24, k.size.y, THICK + 0.1, p.trim.darkened(0.06))
	# Another colour on the inside.
	_solids(k, holes, THICK)
	k.details(true)
	if is_brick:
		_bricks(k, Rect2(-k.size.x / 2.0, BAND + 0.15, k.size.x, k.size.y - BAND - 0.45), 0.5, colour)
	elif holes.is_empty() and k.variant == 1:
		for i in 2:
			var wide := k.random.randf_range(0.9, 1.5)
			var tall := k.random.randf_range(0.6, 1.1)
			var x := k.random.randf_range(-k.size.x / 2.0 + 0.3, k.size.x / 2.0 - wide - 0.3)
			_worn_patch(k, Rect2(x, k.random.randf_range(0.95, k.size.y - tall - 0.35), wide, tall))
	elif holes.is_empty() or holes[0].position.x > -k.size.x / 2.0 + 0.9:
		_worn_patch(k, Rect2(-k.size.x / 2.0 + 0.25, k.random.randf_range(1.0, 1.9), 0.55, 0.45))
	k.details(false)


## Where the plaster came off: a dark hollow with bricks in it.
static func _worn_patch(k: Shapes, area: Rect2) -> void:
	var z := THICK / 2.0 + 0.004
	var middle := area.get_center()
	var points := PackedVector3Array()
	for i in 14:
		var angle := -TAU * i / 14.0
		var far := k.random.randf_range(0.42, 0.66)
		points.append(Vector3(middle.x + cos(angle) * area.size.x * far, middle.y + sin(angle) * area.size.y * far, z))
	k.add_flat("concrete", points, Shapes.BRICK.lerp(k.palette.wall_low, 0.55).darkened(0.2))
	_bricks(k, Rect2(area.position + area.size * 0.08, area.size * 0.84), 1.0, Shapes.BRICK.lerp(k.palette.wall, 0.25))


static func _bricks(k: Shapes, area: Rect2, share: float, colour: Color) -> void:
	const LONG := 0.3
	const TALL := 0.13
	var rows := int(area.size.y / TALL)
	for row in rows:
		var shift := LONG / 2.0 * (row % 2)
		var in_row := int((area.size.x - shift) / LONG)
		for i in in_row:
			var x := area.position.x + shift + (i + 0.5) * LONG
			var y := area.position.y + (row + 0.5) * TALL
			# Round corners for a patch.
			if share >= 1.0 and ((Vector2(x, y) - area.get_center()) / area.size).length() > 0.52:
				continue
			if k.random.randf() > share:
				continue
			k.add_box("concrete", Vector3(x, y, THICK / 2.0 + 0.005), Vector3(LONG - 0.03, TALL - 0.025, 0.05), colour.lightened(k.random.randf_range(-0.04, 0.12)), 0.012)


## A level band of the wall between two heights, with the holes left out.
static func _slice(k: Shapes, holes: Array[Rect2], low: float, high: float, thick: float, colour: Color) -> void:
	var left := -k.size.x / 2.0
	var pieces: Array[Rect2] = []
	for hole in holes:
		var from := maxf(hole.position.y, low)
		var to := minf(hole.end.y, high)
		if to <= from:
			continue
		pieces.append(Rect2(left, low, hole.position.x - left, high - low))
		pieces.append(Rect2(hole.position.x, low, hole.size.x, from - low))
		pieces.append(Rect2(hole.position.x, to, hole.size.x, high - to))
		left = hole.end.x
	pieces.append(Rect2(left, low, k.size.x / 2.0 - left, high - low))
	for piece in pieces:
		if piece.size.x > 0.01 and piece.size.y > 0.01:
			var middle := piece.get_center()
			k.add_box("concrete", Vector3(middle.x, middle.y, 0), Vector3(piece.size.x, piece.size.y, thick), colour, 0.035 if holes.is_empty() and piece.size.y > 1.0 else 0.0)


static func _solids(k: Shapes, holes: Array[Rect2], thick: float) -> void:
	var left := -k.size.x / 2.0
	var pieces: Array[Rect2] = []
	for hole in holes:
		pieces.append(Rect2(left, 0, hole.position.x - left, k.size.y))
		pieces.append(Rect2(hole.position.x, 0, hole.size.x, hole.position.y))
		pieces.append(Rect2(hole.position.x, hole.end.y, hole.size.x, k.size.y - hole.end.y))
		left = hole.end.x
	pieces.append(Rect2(left, 0, k.size.x / 2.0 - left, k.size.y))
	for piece in pieces:
		if piece.size.x > 0.01 and piece.size.y > 0.01:
			k.add_solid(Vector3(piece.get_center().x, piece.get_center().y, 0), Vector3(piece.size.x, piece.size.y, thick))


static func _frame(k: Shapes, hole: Rect2, colour: Color, out: float, has_bottom := true) -> void:
	var deep := THICK + out
	var middle := hole.get_center()
	for side: float in [-1.0, 1.0]:
		k.add_box("wood", Vector3(middle.x + side * hole.size.x / 2.0, middle.y, 0), Vector3(0.13, hole.size.y + 0.12, deep), colour, 0.025)
	k.add_box("wood", Vector3(middle.x, hole.end.y, 0), Vector3(hole.size.x + 0.26, 0.15, deep + 0.05), colour, 0.03)
	if has_bottom:
		k.add_box("wood", Vector3(middle.x, hole.position.y, 0.04), Vector3(hole.size.x + 0.34, 0.12, deep + 0.14), colour.darkened(0.08), 0.03)


static func _window(k: Shapes, hole: Rect2, panes: int) -> void:
	_frame(k, hole, k.palette.trim, 0.08)
	var wide := hole.size.x / panes
	for i in range(1, panes):
		k.add_box("wood", Vector3(hole.position.x + i * wide, hole.get_center().y, 0), Vector3(0.09, hole.size.y, 0.14), k.palette.trim, 0.02)
	if k.variant == 3:
		return
	if k.variant == 2:
		var count := maxi(int(hole.size.y / 0.32), 3)
		for i in count:
			# One board has come off.
			if i == count / 2 and count > 4:
				continue
			k.add_box("wood", Vector3(hole.get_center().x, hole.position.y + (i + 0.5) * hole.size.y / count, 0.19),
					Vector3(hole.size.x + k.random.randf_range(0.2, 0.45), 0.24, 0.05), Shapes.WOOD.lightened(k.random.randf_range(-0.08, 0.14)), 0.012, Vector3(0, 0, k.random.randf_range(-0.05, 0.05)))
		k.add_solid(Vector3(hole.get_center().x, hole.get_center().y, 0.1), Vector3(hole.size.x, hole.size.y, 0.14))
		return
	for i in panes:
		var pane := Rect2(hole.position.x + i * wide + 0.04, hole.position.y + 0.05, wide - 0.08, hole.size.y - 0.1)
		if k.variant == 0 or (i * 7 + panes) % 4 == 0:
			_glass(k, pane)
			k.add_solid(Vector3(pane.get_center().x, pane.get_center().y, 0), Vector3(pane.size.x, pane.size.y, 0.06))
		else:
			_shards(k, pane)


## Dusty glass with the sky painted on it, so that it needs no see-through material.
static func _glass(k: Shapes, pane: Rect2) -> void:
	var middle := pane.get_center()
	k.add_box("stone", Vector3(middle.x, middle.y, 0), Vector3(pane.size.x, pane.size.y, 0.03), Shapes.GLASS, 0.0)
	k.details(true)
	var slope := minf(pane.size.y * 0.4, pane.size.x * 0.5)
	for streak: Vector2 in [Vector2(0.10, 0.16), Vector2(0.34, 0.07)]:
		for side: float in [1.0, -1.0]:
			var z := side * 0.019
			var a := pane.position.x + pane.size.x * streak.x
			var b := a + pane.size.x * streak.y
			var points := PackedVector3Array([Vector3(a, pane.position.y, z), Vector3(a + slope, pane.end.y, z), Vector3(b + slope, pane.end.y, z), Vector3(b, pane.position.y, z)])
			if side < 0.0:
				points.reverse()
			k.add_flat("stone", points, Color("6f929b"))
	k.details(false)


## What is left of a pane along its edges.
static func _shards(k: Shapes, pane: Rect2) -> void:
	k.details(true)
	var corners := [pane.position, Vector2(pane.position.x, pane.end.y), pane.end, Vector2(pane.end.x, pane.position.y)]
	var middle := pane.get_center()
	for i in 4:
		var from: Vector2 = corners[i]
		var to: Vector2 = corners[(i + 1) % 4]
		for s in 3:
			if k.random.randf() < 0.25:
				continue
			var a := from.lerp(to, s / 3.0)
			var b := from.lerp(to, (s + 1) / 3.0)
			var tip := a.lerp(b, k.random.randf()).lerp(middle, k.random.randf_range(0.15, 0.6))
			for side: float in [1.0, -1.0]:
				var points := PackedVector3Array([Vector3(a.x, a.y, side * 0.01), Vector3(b.x, b.y, side * 0.01), Vector3(tip.x, tip.y, side * 0.01)])
				if side < 0.0:
					points.reverse()
				k.add_flat("stone", points, Color("7d9fa6"))
	k.details(false)


static func _door(k: Shapes, hinge: Vector3, angle: float, wide: float) -> void:
	var before := k.at
	k.at = k.at * Shapes.spot(hinge, Vector3(0, angle, 0))
	var colour := k.palette.second
	k.add_box("wood", Vector3(wide / 2.0, 1.16, 0), Vector3(wide - 0.05, 2.28, 0.07), colour, 0.02)
	for side: float in [-1.0, 1.0]:
		k.add_box("stone", Vector3(wide / 2.0, 1.62, side * 0.035), Vector3(wide * 0.62, 0.85, 0.03), Shapes.GLASS, 0.01)
		k.add_box("wood", Vector3(wide / 2.0, 0.6, side * 0.035), Vector3(wide * 0.62, 0.62, 0.03), colour.darkened(0.15), 0.01)
		k.add_box("metal", Vector3(wide * 0.88, 1.08, side * 0.07), Vector3(0.05, 0.3, 0.06), k.palette.trim, 0.01)
	k.at = before


static func _rubble(k: Shapes, count: int, middle: Vector3, spread: float) -> void:
	for i in count:
		var far := k.random.randf() * spread
		var angle := k.random.randf() * TAU
		var big := k.random.randf() < 0.3
		k.add_box("concrete", middle + Vector3(cos(angle) * far, 0.05 + 0.22 * (1.0 - far / spread) * k.random.randf(), sin(angle) * far * 0.7),
				Vector3(0.4, 0.22, 0.3) * k.random.randf_range(0.8, 1.3) if big else Vector3(0.27, 0.11, 0.13),
				k.palette.wall.darkened(0.1) if big else Shapes.BRICK.lightened(k.random.randf() * 0.1), 0.02,
				Vector3(k.random.randf_range(-0.5, 0.5), k.random.randf() * TAU, k.random.randf_range(-0.5, 0.5)))
