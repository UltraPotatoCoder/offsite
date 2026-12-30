extends Node
## The list of test buttons shown in game with F1. Any module can add its own:
##
##   TestMenu.add_button(self, "World", "Go to the desert", _go_to_desert)
##
## A button disappears together with the node that added it. Release builds have no
## test menu, so there the list is simply never shown.

signal changed

## Each entry is { "owner": Node, "group": String, "label": String, "action": Callable }.
var buttons: Array[Dictionary] = []


func add_button(from: Node, group: String, label: String, action: Callable) -> void:
	buttons.append({ "owner": from, "group": group, "label": label, "action": action })
	var remove := _remove_buttons_of.bind(from)
	if not from.tree_exiting.is_connected(remove):
		from.tree_exiting.connect(remove, CONNECT_ONE_SHOT)
	changed.emit()


func _remove_buttons_of(from: Node) -> void:
	buttons = buttons.filter(func(button: Dictionary) -> bool: return button["owner"] != from)
	changed.emit()
