extends RefCounted
## Signs. They say whatever you type in "text", with capitals A to Z, 0 to 9 and - . +

const Shapes := preload("res://modules/places/kit/shapes.gd")


## Loose letters that stand on a roof or hang on a wall. Height is the height of the letters.
static func letters(k: Shapes) -> void:
	k.usual(0.0, 1.0, 0.16)
	k.add_text("metal", Transform3D.IDENTITY, _line(k, "OPEN"), k.size.y, k.main(k.palette.sign_text), k.size.z)


## A board with a frame and letters, standing on its lower edge. Kinds: 0 straight, 1 crooked, 2 on both sides.
static func sign_board(k: Shapes) -> void:
	k.usual(5.0, 1.4)
	var wide := k.size.x
	var high := k.size.y
	var before := k.at
	if k.variant == 1:
		k.at = k.at * Shapes.spot(Vector3.ZERO, Vector3(-0.03, 0, -0.045))
	_board(k, wide, high, _line(k, "SHOP"), k.variant == 2)
	k.at = before


## A board on a steel frame, for on top of a roof or a canopy.
static func sign_roof(k: Shapes) -> void:
	k.usual(7.0, 2.0)
	for i in 4:
		var x := (i / 3.0 - 0.5) * (k.size.x - 1.0)
		k.add_bar("metal", Vector3(x, 0, -0.25), Vector3(x, k.size.y + 0.5, -0.25), 0.06, Shapes.STEEL, 6)
		k.add_bar("metal", Vector3(x, 0, -1.3), Vector3(x, k.size.y * 0.8, -0.25), 0.045, Shapes.STEEL, 5)
	var before := k.at
	k.at = k.at * Shapes.spot(Vector3(0, 0.6, 0), Vector3(-0.03, 0, 0.012))
	_board(k, k.size.x, k.size.y, _line(k, "FUEL"), false)
	k.at = before


## A tall sign by the road, to see from far away. Height is that of the whole sign. Kinds: 0 two posts,
## 1 one post with an arrow. 2 and 3 are the same without the prices.
static func sign_tower(k: Shapes) -> void:
	k.usual(3.4, 9.0)
	var wide := k.size.x
	var high := k.size.y
	var board := minf(wide * 0.5, high * 0.3)
	var steel := k.palette.trim.lerp(Shapes.STEEL, 0.3)
	k.add_box("concrete", Vector3(0, 0.1, 0), Vector3(wide * 0.9, 0.9, 1.3), Shapes.CONCRETE, 0.1)
	if k.variant % 2 == 1:
		k.add_round("metal", Transform3D.IDENTITY, PackedVector2Array([Vector2(0.34, 0), Vector2(0.34, 0.8), Vector2(0.26, 1.0), Vector2(0.2, high - board * 2.0 - 1.0), Vector2(0.13, high - board * 2.0 - 0.85), Vector2(0.08, high - board - 0.1), Vector2(0.08, high)]), steel, 12)
		k.add_solid_post(Vector3.ZERO, 0.3, high)
	else:
		for side: float in [-1.0, 1.0]:
			k.add_box("metal", Vector3(side * wide * 0.36, high / 2.0, 0), Vector3(0.3, high, 0.3), steel, 0.05)
			k.add_solid(Vector3(side * wide * 0.36, high / 2.0, 0), Vector3(0.3, high, 0.3))
	var before := k.at
	k.at = before * Shapes.spot(Vector3(0, high - board - 0.1, 0), Vector3(0, 0, 0.015))
	_board(k, wide, board, _line(k, "FUEL"), true)
	if k.variant % 2 == 1:
		# An arrow that bends over the top and points down to the pumps.
		var paint := k.palette.trim
		k.add_box("metal", Vector3(0.15, board + 0.32, 0), Vector3(wide + 0.4, 0.3, 0.34), paint, 0.05)
		k.add_box("metal", Vector3(-wide / 2.0 - 0.2, board * 0.5 + 0.1, 0), Vector3(0.3, board + 0.72, 0.34), paint, 0.05)
		for side: float in [-1.0, 1.0]:
			k.add_box("metal", Vector3(-wide / 2.0 - 0.2 + side * 0.24, -0.18, 0), Vector3(0.26, 0.9, 0.34), paint, 0.04, Vector3(0, 0, side * -0.8))
	if k.variant >= 2:
		k.at = before
		return
	# The smaller board with the prices, some of them gone.
	k.at = before * Shapes.spot(Vector3(0, high - board * 2.0 - 0.9, 0))
	k.add_box("metal", Vector3(0, board * 0.5, 0), Vector3(wide * 0.84, board * 0.95, 0.3), k.palette.trim, 0.05)
	for turned in 2:
		k.at = before * Shapes.spot(Vector3(0, high - board * 2.0 - 0.9, 0), Vector3(0, PI * turned, 0))
		k.details(true)
		for row in 2:
			var y := board * (0.56 - 0.4 * row)
			k.add_box("metal", Vector3(0, y + board * 0.14, 0.15), Vector3(wide * 0.74, board * 0.34, 0.04), Shapes.DARK, 0.01)
			k.add_text("metal", Shapes.spot(Vector3(0.1, y + board * 0.03, 0.17)), ["2.4 7", "1 90"][row], board * 0.22, Color("e6dcc4"), 0.03)
		k.details(false)
	k.at = before


## A small sign that sticks out from a wall.
static func sign_hanging(k: Shapes) -> void:
	k.usual(1.5, 0.6)
	k.add_bar("metal", Vector3(0, 0.15, 0), Vector3(0, 0.15, k.size.x + 0.25), 0.03, Shapes.DARK, 5)
	k.add_bar("metal", Vector3(0, 0.6, 0), Vector3(0, 0.17, k.size.x * 0.8), 0.02, Shapes.DARK, 4)
	var before := k.at
	k.at = k.at * Shapes.spot(Vector3(0, -k.size.y, k.size.x / 2.0 + 0.18), Vector3(0.05, PI / 2.0, 0))
	_board(k, k.size.x, k.size.y, _line(k, "OPEN"), true)
	k.at = before


## A round sign. Kinds: 0 a star, 1 a plus, 2 a wrench.
static func sign_round(k: Shapes) -> void:
	k.usual(1.8)
	var r := k.size.x / 2.0
	var face := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, r, 0))
	k.add_round("metal", face, PackedVector2Array([Vector2(r, 0), Vector2(r, 0.16)]), k.palette.trim, 18)
	k.add_round("metal", face, PackedVector2Array([Vector2(r * 0.86, 0.1), Vector2(r * 0.86, 0.2)]), k.main(k.palette.sign_board), 18)
	var paint := k.palette.sign_text
	if k.variant == 0:
		for i in 5:
			var a := PI / 2.0 + TAU * i / 5.0
			var tip := Vector3(cos(a), sin(a), 0) * r * 0.72
			var left := Vector3(cos(a + PI / 5.0), sin(a + PI / 5.0), 0) * r * 0.3
			var right := Vector3(cos(a - PI / 5.0), sin(a - PI / 5.0), 0) * r * 0.3
			var middle := Vector3(0, r, 0.3)
			k.add_flat("metal", PackedVector3Array([middle, Vector3(0, r, 0.215) + left, Vector3(0, r, 0.215) + tip]), paint)
			k.add_flat("metal", PackedVector3Array([middle, Vector3(0, r, 0.215) + tip, Vector3(0, r, 0.215) + right]), paint.darkened(0.14))
	elif k.variant == 1:
		k.add_box("metal", Vector3(0, r, 0.22), Vector3(r * 1.1, r * 0.36, 0.06), paint, 0.02)
		k.add_box("metal", Vector3(0, r, 0.225), Vector3(r * 0.36, r * 1.1, 0.06), paint, 0.02)
	else:
		var turn := Vector3(0, 0, 0.78)
		k.add_box("metal", Vector3(0, r, 0.22), Vector3(r * 0.95, r * 0.2, 0.07), paint, 0.02, turn)
		for end: float in [-1.0, 1.0]:
			var tip := Vector3(0, r, 0.22) + Basis(Vector3.BACK, 0.78) * Vector3(end * r * 0.52, 0, 0)
			for side: float in [-1.0, 1.0]:
				k.add_box("metal", tip + Basis(Vector3.BACK, 0.78) * Vector3(end * r * 0.08, side * r * 0.16, 0), Vector3(r * 0.34, r * 0.13, 0.08), paint, 0.02, turn + Vector3(0, 0, side * end * 0.35))


static func _line(k: Shapes, usual: String) -> String:
	return k.text if k.text else usual


static func _board(k: Shapes, wide: float, high: float, line: String, both: bool) -> void:
	var colour := k.main(k.palette.sign_board)
	var frame := k.palette.trim
	k.add_box("metal", Vector3(0, high / 2.0, 0), Vector3(wide, high, 0.2), colour, 0.05)
	k.add_solid(Vector3(0, high / 2.0, 0), Vector3(wide, high, 0.24))
	for end: float in [0.0, 1.0]:
		k.add_box("metal", Vector3(0, end * high, 0), Vector3(wide + 0.16, 0.13, 0.32), frame, 0.03)
		k.add_box("metal", Vector3((end - 0.5) * wide, high / 2.0, 0), Vector3(0.13, high + 0.1, 0.32), frame, 0.03)
	# As large as fits.
	var unit := 0.0
	for letter in line:
		unit += Shapes.LETTERS.width(letter) + 0.75
	var tall := minf(high * 0.62, (wide - 0.5) / maxf(unit, 1.0) * 5.0)
	for turned in (2 if both else 1):
		k.add_text("metal", Shapes.spot(Vector3.ZERO, Vector3(0, PI * turned, 0)) * Shapes.spot(Vector3(0, (high - tall) / 2.0, 0.09)), line, tall, k.palette.sign_text, 0.1)
