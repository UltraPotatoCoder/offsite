extends Node
## The list of test buttons and sliders shown in game with F1. Any module can add its own:
##
##   TestMenu.add_button(self, "World", "Go to the desert", _go_to_desert)
##   TestMenu.add_slider(self, "Climate", "Time of day", 0.0, 24.0, _get_hour, _set_hour)
##
## They disappear together with the node that added them. Release builds have no
## test menu, so there the list is simply never shown.

signal changed

## Each entry is { "owner": Node, "group": String, "label": String, "action": Callable }.
## Sliders also have "from" and "to", and "value", a Callable that returns where it is.
var buttons: Array[Dictionary] = []


func add_button(from: Node, group: String, label: String, action: Callable) -> void:
	_add(from, { "owner": from, "group": group, "label": label, "action": action })


## [param action] is called with the new value whenever the slider is moved.
func add_slider(from: Node, group: String, label: String, low: float, high: float, value: Callable, action: Callable) -> void:
	_add(from, {
		"owner": from, "group": group, "label": label, "action": action, "from": low, "to": high, "value": value,
	})


func _add(from: Node, entry: Dictionary) -> void:
	buttons.append(entry)
	var remove := _remove_buttons_of.bind(from)
	if not from.tree_exiting.is_connected(remove):
		from.tree_exiting.connect(remove, CONNECT_ONE_SHOT)
	changed.emit()


func _remove_buttons_of(from: Node) -> void:
	buttons = buttons.filter(func(button: Dictionary) -> bool: return button["owner"] != from)
	changed.emit()
