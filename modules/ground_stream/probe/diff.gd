extends SceneTree
## Saves where two pictures differ: godot --headless --script ... -- a b out


func _initialize() -> void:
	var files := OS.get_cmdline_user_args()
	var a := Image.load_from_file(files[0])
	var b := Image.load_from_file(files[1])
	a.resize(960, 540)
	b.resize(960, 540)
	var out := Image.create_empty(960, 1080, false, Image.FORMAT_RGB8)
	for y in 540:
		for x in 960:
			var one := a.get_pixel(x, y)
			var two := b.get_pixel(x, y)
			out.set_pixel(x, y, one)
			var apart := (absf(one.r - two.r) + absf(one.g - two.g) + absf(one.b - two.b)) * 2.0
			out.set_pixel(x, y + 540, Color(apart, apart, apart))
	out.save_png(files[2])
	quit()
