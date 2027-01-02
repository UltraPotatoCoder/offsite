extends Node
## Press F6 here to play the real game with the video settings in it: Esc, then Video
## settings. It is only needed until game/ and the pause menu have them.

const MENU := preload("res://modules/graphics/video_menu.tscn")

var graphics := Graphics.new()
var menu: VideoMenu = MENU.instantiate()


func _ready() -> void:
	add_child(graphics)
	menu.graphics = graphics
	add_child(menu)
	_add_button()
	# The game is ready before this node, so it has made the level by the time this is called.
	Events.session_starting.connect(_connect_level)
	Events.session_ended.connect(func(_reason: String) -> void:
		graphics.leave()
		menu.hide())


func _connect_level() -> void:
	var level: Node3D = $Main/Level
	var world: World = level.get_node(^"World")
	graphics.trees_changed.connect(world.get_node(^"Scatter").set_reach)
	graphics.grass_changed.connect(world.get_node(^"Grass").set_reach)
	var climate := level.get_node(^"Climate")
	graphics.show_in(climate.get_node(^"WorldEnvironment").environment,
			[climate.get_node(^"Sun"), climate.get_node(^"Moon")], world.terrain)


func _add_button() -> void:
	var resume: Button = $Main/SessionMenu.get_node(^"%ResumeButton")
	var button := Button.new()
	button.text = "Video settings"
	button.pressed.connect(menu.open)
	menu.closed.connect(button.grab_focus)
	# The pause menu would show through the settings.
	var paused: Control = $Main/SessionMenu/Paused
	button.pressed.connect(func() -> void: paused.modulate.a = 0.0)
	menu.visibility_changed.connect(func() -> void:
		if not menu.visible:
			paused.modulate.a = 1.0)
	resume.add_sibling(button)
