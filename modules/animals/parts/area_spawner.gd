class_name AreaSpawner
extends Node
## Keeps groups of something around the players, and takes them away again once everybody is
## far from them. Runs on the host only.

const TRY_EVERY := 0.5

@export var far := 260.0 ## Groups appear no further from a player than this, in metres.
@export var forget := 380.0 ## They go away when every player is further than this.

## Returns an Array[Vector3] with where the players are.
var centres := Callable()

var _kinds: Array[Dictionary] = []
var _until_try := 0.0


## Keeps up to [param count] groups around each player, no closer than [param near] when they
## appear. [param fits] takes a position and tells if it is a good one. [param make] takes a
## position and returns the new group as an Array[Node3D]. A group that died out leaves its
## place empty for [param refill_seconds].
func add(count: int, near: float, apart: float, refill_seconds: float, fits: Callable, make: Callable) -> void:
	var groups: Array[Dictionary] = []
	_kinds.append({
		"count": count, "near": near, "apart": apart, "refill": refill_seconds,
		"fits": fits, "make": make, "groups": groups,
	})


## Takes a group away when everybody is far from it, without ever replacing it.
func add_once(members: Array[Node3D]) -> void:
	var groups: Array[Dictionary] = [{ "place": members[0].global_position, "members": members, "empty_for": 0.0 }]
	_kinds.append({ "count": 0, "refill": 0.0, "groups": groups })


func _physics_process(delta: float) -> void:
	_until_try -= delta
	if _until_try > 0.0 or not centres.is_valid() or not multiplayer.is_server():
		return
	_until_try = TRY_EVERY
	var players: Array[Vector3] = centres.call()
	_kinds = _kinds.filter(func(kind: Dictionary) -> bool: return kind["count"] > 0 or not kind["groups"].is_empty())
	for kind in _kinds:
		_tidy(kind, players)
		for player in players:
			_try_to_add(kind, player, players)


func _tidy(kind: Dictionary, players: Array[Vector3]) -> void:
	var groups: Array[Dictionary] = kind["groups"]
	for i in range(groups.size() - 1, -1, -1):
		var group := groups[i]
		var members: Array = group["members"].filter(func(member: Variant) -> bool: return is_instance_valid(member))
		group["members"] = members
		if members.is_empty():
			group["empty_for"] += TRY_EVERY
			if group["empty_for"] >= kind["refill"]:
				groups.remove_at(i)
			continue
		group["place"] = (members[0] as Node3D).global_position
		if members.all(func(member: Node3D) -> bool: return _nearest(member.global_position, players) > forget):
			for member: Node3D in members:
				member.queue_free()
			groups.remove_at(i)


func _try_to_add(kind: Dictionary, player: Vector3, players: Array[Vector3]) -> void:
	var groups: Array[Dictionary] = kind["groups"]
	var close := groups.filter(func(group: Dictionary) -> bool: return _flat_distance(group["place"], player) < forget)
	if close.size() >= kind["count"]:
		return
	var place := player + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(kind["near"], far)
	if _nearest(place, players) < kind["near"]:
		return
	for group in groups:
		if _flat_distance(group["place"], place) < kind["apart"]:
			return
	if kind["fits"].call(place):
		groups.append({ "place": place, "members": kind["make"].call(place), "empty_for": 0.0 })


func _nearest(place: Vector3, players: Array[Vector3]) -> float:
	var nearest := INF
	for player in players:
		nearest = minf(nearest, _flat_distance(place, player))
	return nearest


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
