extends RefCounted
## What stands at the start line of a dirt bike track.

const Shapes := preload("res://modules/places/kit/shapes.gd")


## A gate over a track, which goes through along z. Width is the free space between its legs, and
## height that below the beam. Its feet go deep, for ground that is not flat. Text is what it says.
static func race_gate(k: Shapes) -> void:
	k.usual(14.5, 4.9)
	var wide := k.size.x
	var high := k.size.y
	var paint := k.main(k.palette.accent)
	var deep := 1.1
	for side: float in [-1.0, 1.0]:
		var x := side * (wide / 2.0 + 0.45)
		k.add_solid_box("concrete", Vector3(x, 0.55 - 0.9, 0), Vector3(0.9, 1.8, 2.1), Shapes.CONCRETE, 0.08)
		# Two legs with crossbars between them.
		for z: float in [-0.5, 0.5]:
			k.add_box("metal", Vector3(x, (high + deep) / 2.0 + 0.2, z), Vector3(0.24, high + deep - 0.6, 0.24), Shapes.STEEL, 0.03)
			k.add_box("metal", Vector3(x, 1.5, z), Vector3(0.3, 2.0, 0.3), paint, 0.03)
		for i in 4:
			var low := 0.7 + i * (high - 0.5) / 4.0
			var way := 0.5 if i % 2 == 0 else -0.5
			k.add_bar("metal", Vector3(x, low, -way), Vector3(x, low + (high - 0.5) / 4.0, way), 0.05, Shapes.STEEL, 5)
		k.add_solid(Vector3(x, high / 2.0 + 0.5, 0), Vector3(0.3, high + 1.0, 1.3))
	# The beam, and the zigzag in it.
	var long := wide + 1.8
	for y: float in [0.0, deep]:
		for z: float in [-0.5, 0.5]:
			k.add_box("metal", Vector3(0, high + y, z), Vector3(long, 0.16, 0.16), Shapes.STEEL, 0.02)
	var steps := 14
	for i in steps:
		var x := (float(i) / steps - 0.5) * (long - 0.4)
		var next := x + (long - 0.4) / steps
		var up := i % 2 == 0
		for z: float in [-0.5, 0.5]:
			k.add_bar("metal", Vector3(x, high + (0.0 if up else deep), z), Vector3(next, high + (deep if up else 0.0), z), 0.035, Shapes.STEEL, 4)
	k.add_solid(Vector3(0, high + deep / 2.0, 0), Vector3(long, deep + 0.2, 1.1))
	# The sign in the middle, with a chequered strip on both sides of it.
	var board := Vector2(5.4, 1.5)
	for turned in 2:
		var before := k.at
		k.at = before * Shapes.spot(Vector3.ZERO, Vector3(0, PI * turned, 0))
		k.add_box("metal", Vector3(0, high + deep / 2.0, 0.68), Vector3(board.x, board.y, 0.14), paint, 0.04)
		for end: float in [-1.0, 1.0]:
			k.add_box("metal", Vector3(0, high + deep / 2.0 + end * board.y / 2.0, 0.68), Vector3(board.x + 0.16, 0.12, 0.24), k.palette.trim, 0.03)
			k.add_box("metal", Vector3(end * board.x / 2.0, high + deep / 2.0, 0.68), Vector3(0.12, board.y, 0.24), k.palette.trim, 0.03)
		k.add_text("metal", Shapes.spot(Vector3(0, high + deep / 2.0 - 0.42, 0.74)), k.text if k.text else "START", 0.84, k.palette.sign_text, 0.1)
		var square := 0.34
		for end: float in [-1.0, 1.0]:
			k.add_box("metal", Vector3(end * (board.x / 2.0 + 0.3 + square * 5.0), high + deep / 2.0, 0.62), Vector3(square * 10.0, square * 3.0, 0.06), Shapes.DARK, 0.0)
			for column in 10:
				for row in 3:
					# A few have come off.
					if (column + row) % 2 == 0 and k.random.randf() > 0.08:
						k.add_box("metal", Vector3(end * (board.x / 2.0 + 0.3 + square * (column + 0.5)), high + deep / 2.0 + (row - 1) * square, 0.64), Vector3(square, square, 0.05), k.palette.sign_text, 0.0)
		k.at = before


## The frame of a scoreboard with a dark screen. TimeBoard writes on it, so its sizes belong
## to the numbers at the top of modules/races/time_board.gd.
static func race_board(k: Shapes) -> void:
	k.usual(6.0, 5.2)
	var wide := k.size.x
	var top := k.size.y
	var paint := k.main(k.palette.accent)
	var title := 0.95
	var low := 1.35
	for side: float in [-1.0, 1.0]:
		var x := side * wide * 0.36
		k.add_solid_box("concrete", Vector3(x, -0.3, -0.25), Vector3(0.9, 1.3, 1.1), Shapes.CONCRETE, 0.07)
		k.add_box("metal", Vector3(x, top / 2.0, -0.25), Vector3(0.28, top, 0.28), Shapes.STEEL, 0.03)
		k.add_bar("metal", Vector3(x, 0.3, -0.7), Vector3(x, 2.6, -0.3), 0.06, Shapes.STEEL, 5)
	# The screen sits a little back in its frame.
	k.add_box("metal", Vector3(0, (low + top - title) / 2.0, 0.04), Vector3(wide, top - title - low, 0.24), Color("1d2124"), 0.02)
	k.add_solid(Vector3(0, (low + top) / 2.0, 0), Vector3(wide, top - low, 0.4))
	k.add_box("metal", Vector3(0, top - title / 2.0, 0.02), Vector3(wide + 0.1, title, 0.34), paint, 0.04)
	for y: float in [low, top - title, top]:
		k.add_box("metal", Vector3(0, y, 0.04), Vector3(wide + 0.24, 0.13, 0.46), k.palette.trim, 0.03)
	for side: float in [-1.0, 1.0]:
		k.add_box("metal", Vector3(side * wide / 2.0, (low + top) / 2.0, 0.04), Vector3(0.14, top - low, 0.46), k.palette.trim, 0.03)
	# The battery behind it, and the cable up to the solar panel.
	k.add_box("metal", Vector3(0.5, 2.1, -0.32), Vector3(0.9, 1.0, 0.45), k.palette.second, 0.05)
	k.details(true)
	k.add_line("metal", PackedVector3Array([Vector3(0.5, 2.6, -0.35), Vector3(0.55, 3.6, -0.2), Vector3(0.3, top + 0.1, -0.2)]), 0.03, Shapes.DARK, 4)
	# Thin lines between the four rows.
	for i in 3:
		k.add_box("metal", Vector3(0, 3.39 - i * 0.58, 0.165), Vector3(wide - 0.5, 0.02, 0.01), Color("3a4045"), 0.0)
	k.details(false)
