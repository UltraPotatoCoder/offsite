extends SceneTree
## Puts pictures side by side, two in a row: godot --headless --script ... -- out a b c ...


func _initialize() -> void:
	var files := OS.get_cmdline_user_args()
	var rows := (files.size()) / 2
	var out := Image.create_empty(1920, 540 * rows, false, Image.FORMAT_RGB8)
	for i in range(1, files.size()):
		var image := Image.load_from_file(files[i])
		image.convert(Image.FORMAT_RGB8)
		image.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(image, Rect2i(0, 0, 960, 540), Vector2i((i - 1) % 2 * 960, (i - 1) / 2 * 540))
	out.save_jpg(files[0])
	quit()
