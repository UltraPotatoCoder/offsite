extends Node
## Press F6 here to play the real game with the animals in it. The F1 menu has a button for
## each animal under Animals. It is only needed until game/level.gd has the animals itself.

const WILDLIFE := preload("res://modules/animals/wildlife.tscn")


func _ready() -> void:
	# The game is ready before this node, so it has made the level by the time this is called.
	Events.session_starting.connect(_add_animals)


func _add_animals() -> void:
	var level: Node3D = $Main/Level
	var world: World = level.get_node(^"World")
	var wildlife: Wildlife = WILDLIFE.instantiate()
	wildlife.around.ground_height = world.ground_height
	wildlife.around.water_height = world.water_height
	wildlife.around.ground_kind = world.ground_kind
	wildlife.players = _noticeable_players.bind(level.get_node(^"Players"))
	level.add_child(wildlife)


## Every player, and from how many metres animals hear them.
func _noticeable_players(players: Node) -> Array[SenseTarget]:
	var found: Array[SenseTarget] = []
	for player: CapsulePlayer in players.get_children():
		var noise := 4.0 if player.stance == CapsulePlayer.Stance.CROUCH else 15.0
		found.append(SenseTarget.new(&"player", player.peer_id, player.global_position, noise))
	# A rider is where the bike is.
	for bike: Motorcycle in get_tree().get_nodes_in_group(Motorcycle.GROUP):
		for target in found:
			if target.id == bike.rider_id:
				target.place = bike.global_position
				target.noise = 70.0
	return found
