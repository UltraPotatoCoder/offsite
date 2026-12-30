extends PanelContainer
## Shows the buttons that modules registered with TestMenu, grouped by module.

@onready var _rows: VBoxContainer = %Rows


func _ready() -> void:
	TestMenu.changed.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()

	var groups: Array[String] = []
	for button in TestMenu.buttons:
		if button["group"] not in groups:
			groups.append(button["group"])
	for group in groups:
		var heading := Label.new()
		heading.text = group
		_rows.add_child(heading)
		for entry in TestMenu.buttons:
			if entry["group"] == group:
				var button := Button.new()
				button.text = entry["label"]
				button.pressed.connect(entry["action"])
				_rows.add_child(button)
