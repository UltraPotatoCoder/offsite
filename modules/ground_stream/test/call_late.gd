extends Node
## Calls something in every frame, in the order that its process_priority says.

var call_this := Callable()


func _process(delta: float) -> void:
	call_this.call(delta)
