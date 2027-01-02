class_name Inventories
extends Node3D
## Everything that is carried: each player's backpack, the bags on each bike, what is in the
## places you can search, and what lies on the ground, such as the backpack of somebody who
## died. Put inventories.tscn in a level, and see game/level.gd for the rest.
##
## Only the host changes anything. A player asks, the host checks and does it, and then
## sends the result to everybody. So when two players grab the same item, the first one gets
## it and the second request no longer fits what is in that slot.
##
## A holder is a player, a bike, a storage, which is anything you can search, or a pack, which
## is a backpack on the ground. It has one or more bags, and a slot in them is a Vector2i:
## which bag, and which slot.

signal changed(holder: String)
## The player on this PC ate, drank or used one of these. The host has already taken it.
signal used(item: ItemData)
## The player on this PC wants to put this item down in the world.
signal placing_asked(item: StringName)

const FUEL := &"fuel"
const BACKPACK := preload("res://modules/inventory/bags/small_backpack.tres")
const DROPPED_PACK := preload("res://modules/inventory/dropped_pack.tscn")
## What the small fire to boil water costs. Step 6 brings real campfires.
const FIRE: Dictionary[StringName, int] = { &"wood": 1, &"matches": 1 }
## How far away somebody can still take or put down an item, in metres.
const REACH := 4.0
## The same for the bags on a bike, from its middle. They close when it gets further away.
const BIKE_REACH := 2.5
## A bike this close is used to pack up a tent, and to get it from.
const PACKING_REACH := 8.0
## The same for a storage, from the middle of its Interactable. A bus is long.
const STORAGE_REACH := 5.0
## A storage is filled again this many game days after somebody last opened it, once nobody is
## within REFILL_DISTANCE metres.
const REFILL_DAYS := 3.0
const REFILL_DISTANCE := 150.0
const REFILL_CHECK_SECONDS := 5.0

## Finds the player with a peer id, or null. The level sets it.
var player_of := Callable()
## Returns how many game days have passed, with a fraction. The level sets it.
var days_passed := Callable()
## Takes an ItemData, and returns why using it up would be a waste for the player on this PC,
## or an empty text. The level sets it.
var refusal := Callable()

var _bags: Dictionary[String, Array] = {}
## Where the bags of each bike, the storages and the packs are.
var _places: Dictionary[String, Node3D] = {}
## Each storage is { "kind": BagData, "roll": Callable, "opened": float }. On the host,
## "opened" is the day somebody last looked inside. It only has bags once it was opened.
var _storages: Dictionary[String, Dictionary] = {}
## Puts litres in the tank of each bike, and returns how many went in.
var _tanks: Dictionary[String, Callable] = {}
var _since_refill_check := 0.0
var _dropped: Dictionary[int, DroppedItem] = {}
var _packs: Dictionary[String, Node3D] = {}
## For the next thing on the ground.
var _next_number := 1
## The bike that the player on this PC rides, or empty.
var _riding := ""

@onready var _screen: InventoryScreen = $Screen


func _ready() -> void:
	_screen.setup(self)
	Events.session_started.connect(_on_session_started)
	Events.player_joined.connect(_on_player_joined)
	Events.player_left.connect(_on_player_left)
	Events.ride_started.connect(_on_ride_started)
	Events.ride_ended.connect(_on_ride_ended)
	SaveGame.register_section(&"inventory", _world_to_values, _world_from_values)
	for item in Items.all_items():
		var count := mini(item.max_stack, 5)
		TestMenu.add_button(self, "Items", "%d %s" % [count, item.display_name],
				func() -> void: _ask_to_give.rpc_id(1, item.id, count))
	TestMenu.add_button(self, "Loot", "Refill everything", func() -> void: _ask_to_refill.rpc_id(1))


func _exit_tree() -> void:
	SaveGame.unregister_section(&"inventory")


func _process(delta: float) -> void:
	_since_refill_check += delta
	if _since_refill_check > REFILL_CHECK_SECONDS and multiplayer.is_server():
		_since_refill_check = 0.0
		_refill_storages()


## F while riding opens the bags of that bike. On foot it goes through their Interactable.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("bike_bags") and not _riding.is_empty() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		get_viewport().set_input_as_handled()
		_screen.open(_riding)


## Call it on every PC, with the same name on each. [param fill_tank] takes litres and returns
## how many went in.
func add_bike(bike_name: String, bags: BikeBags, fill_tank: Callable) -> void:
	var holder := "bike_" + bike_name
	_tanks[holder] = fill_tank
	_places[holder] = bags
	bags.opened.connect(func() -> void: _screen.open(holder))
	if multiplayer.is_server():
		_add_holder(holder, bags.bags)


## Something to search. Call it on every PC, with the same name on each. [param kind] is the
## name of a file in bags. [param roll] returns what is inside, as a list of
## { "item": StringName, "count": int }. Only the host calls it, when somebody looks inside.
func add_storage(storage_name: String, handle: Interactable, kind: StringName, roll: Callable) -> void:
	var holder := "storage_" + storage_name
	_places[holder] = handle
	_storages[holder] = { "kind": load(Bag.FOLDER + kind + ".tres"), "roll": roll, "opened": 0.0 }
	handle.used.connect(func(_peer_id: int) -> void: _ask_to_search.rpc_id(1, holder))
	_show_if_empty(holder)


func my_holder() -> String:
	return _holder_of(multiplayer.get_unique_id())


func bags_of(holder: String) -> Array[Bag]:
	var found: Array[Bag] = []
	found.assign(_bags.get(holder, []))
	return found


## Whether the player can use these bags from where they are now.
func can_reach(peer_id: int, holder: String) -> bool:
	if holder == _holder_of(peer_id):
		return true
	var reach := BIKE_REACH
	if _storages.has(holder):
		reach = STORAGE_REACH
	elif _packs.has(holder):
		reach = REACH
	return _places.has(holder) and _is_near(peer_id, _places[holder].global_position, reach)


## Whether these bags are loot, so that nothing can be put in.
func is_take_only(holder: String) -> bool:
	return _storages.has(holder) and _storages[holder]["kind"].take_only


func is_pack(holder: String) -> bool:
	return _packs.has(holder)


func is_empty(holder: String) -> bool:
	return bags_of(holder).all(func(bag: Bag) -> bool: return bag.is_empty())


## Where the backpacks of players who died lie.
func pack_places() -> Array[Vector3]:
	var places: Array[Vector3] = []
	for pack: Node3D in _packs.values():
		places.append(pack.global_position)
	return places


## Whether the backpack on this PC has something that boiling makes better.
func can_boil() -> bool:
	return bags_of(my_holder()).any(func(bag: Bag) -> bool:
		return bag.items.any(func(item: StringName) -> bool:
			return not item.is_empty() and not Items.get_item(item).boils_into.is_empty()))


## Gives a holder another bag in place of one it has, with everything that was in it.
## Returns false and changes nothing when that does not fit. Only for the host.
func change_bag(holder: String, index: int, kind: BagData) -> bool:
	var before: Bag = _bags[holder][index]
	var after := Bag.new(kind)
	for slot in before.items.size():
		if before.is_free(slot):
			continue
		var left := after.add(before.items[slot], before.counts[slot], true)
		if after.add(before.items[slot], left, false) > 0:
			return false
	_bags[holder][index] = after
	_share(holder)
	return true


# --- For other parts of the game, on the host ---------------------------------------

## Puts items in a player's backpack, and what does not fit on the ground.
func give(peer_id: int, item: StringName, count: int) -> void:
	var holder := _holder_of(peer_id)
	var left := _add(holder, item, count)
	if left > 0:
		_lay_down(item, left, _ground_below((player_of.call(peer_id) as Node3D).global_position))
	_share(holder)


## How many of an item a player has in their backpack.
func count_of(peer_id: int, item: StringName) -> int:
	var total := 0
	for bag in bags_of(_holder_of(peer_id)):
		total += bag.count_of(item)
	return total


## Takes items out of a player's backpack. Returns false and takes nothing when they do not
## have that many.
func take(peer_id: int, item: StringName, count: int) -> bool:
	if count_of(peer_id, item) < count:
		return false
	_take_from(_holder_of(peer_id), item, count)
	return true


## Takes one of an item out of a player's backpack, or else out of the bags of a bike close by.
func take_to_place(peer_id: int, item: StringName) -> bool:
	for holder in [_holder_of(peer_id), _bike_near(peer_id)]:
		if bags_of(holder).any(func(bag: Bag) -> bool: return bag.count_of(item) > 0):
			_take_from(holder, item, 1)
			return true
	return false


## Packs something large, such as a tent: onto a bike close by, or else in the player's
## backpack. Returns false when there is no room.
func pack_up(peer_id: int, item: StringName) -> bool:
	var bike := _bike_near(peer_id)
	if not bike.is_empty() and _add_to_back(bike, item):
		_tell.rpc_id(peer_id, "Packed onto the bike")
		return true
	if _add(_holder_of(peer_id), item, 1) == 0:
		_share(_holder_of(peer_id))
		_tell.rpc_id(peer_id, "Packed in your backpack")
		return true
	_tell.rpc_id(peer_id, "No room. Make some on the bike or in your backpack")
	return false


## Puts one of an item in the bags of a bike, in the roll at the back if it can. Returns false
## when there is no room.
func put_on_bike(bike_name: String, item: StringName) -> bool:
	return _add_to_back("bike_" + bike_name, item)


## Boils everything in a player's backpack that can be boiled, and returns how many that
## were. The fire is paid for somewhere else, so a campfire can call this too.
func boil(peer_id: int) -> int:
	var total := 0
	for bag in bags_of(_holder_of(peer_id)):
		for slot in bag.items.size():
			var boiled := &"" if bag.is_free(slot) else Items.get_item(bag.items[slot]).boils_into
			if not boiled.is_empty():
				bag.items[slot] = boiled
				total += bag.counts[slot]
	_share(_holder_of(peer_id))
	return total


# --- Asking the host ----------------------------------------------------------------
# [param item] is what the player saw in the slot. If it has changed, nothing happens.

func move(holder: String, at: Vector2i, item: StringName, count: int, to_holder: String, to: Vector2i) -> void:
	_ask_to_move.rpc_id(1, holder, at, item, count, to_holder, to)


## Moves a whole slot to wherever there is room.
func send(holder: String, at: Vector2i, item: StringName, to_holder: String) -> void:
	_ask_to_send.rpc_id(1, holder, at, item, to_holder)


func has_tank(holder: String) -> bool:
	return _tanks.has(holder)


## Fills up a bike with the fuel in its bags and in the player's backpack.
func fill_tank(holder: String) -> void:
	_ask_to_fill_tank.rpc_id(1, holder)


## Takes everything that fits in the backpack.
func take_all(holder: String) -> void:
	_ask_to_take_all.rpc_id(1, holder)


## Eats, drinks or uses one of what is in a slot, or starts putting it down in the world.
func use(holder: String, at: Vector2i, item: StringName) -> void:
	var data := Items.get_item(item)
	if data.can_be_placed():
		# The host takes it from one of these two once there is a place for it.
		if holder == my_holder() or _tanks.has(holder):
			placing_asked.emit(item)
		else:
			Events.player_told.emit("Take it with you first")
	elif data.can_be_used_up():
		var reason: String = refusal.call(data) if refusal.is_valid() else ""
		if reason.is_empty():
			_ask_to_use.rpc_id(1, holder, at, item)
		else:
			Events.player_told.emit(reason)


## Makes a small fire and boils the water in the backpack.
func make_fire_and_boil() -> void:
	if _riding.is_empty():
		_ask_to_boil.rpc_id(1)
	else:
		Events.player_told.emit("Get off the bike first")


## Fills every empty bottle in the backpack at a river.
func fill_bottles() -> void:
	_ask_to_fill_bottles.rpc_id(1)


## Leaves the backpack at [param place] with everything in it, because the player died.
func drop_backpack(place: Vector3) -> void:
	_ask_to_drop_backpack.rpc_id(1, place)


## Puts items on the ground in front of the player.
func drop(holder: String, at: Vector2i, item: StringName, count: int) -> void:
	var player: Node3D = player_of.call(multiplayer.get_unique_id())
	if player != null:
		# Worked out here, because the host only has solid ground around its own player.
		var ahead := -player.global_basis.z * 0.9 + player.global_basis.x * randf_range(-0.3, 0.3)
		_ask_to_drop.rpc_id(1, holder, at, item, count, _ground_below(player.global_position + ahead))


# --- On the host --------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func _ask_to_move(holder: String, at: Vector2i, item: StringName, count: int, to_holder: String, to: Vector2i) -> void:
	var from_bag := _bag_with(holder, at, item)
	var to_bag := _usable_bag(to_holder, to)
	if from_bag == null or to_bag == null or count <= 0 or (from_bag == to_bag and at == to):
		return
	count = mini(count, from_bag.counts[at.y])
	var fits := to_bag.is_free(to.y) or to_bag.items[to.y] == item
	if to_bag.data.take_only or (from_bag.data.take_only and not fits):
		_tell.rpc_id(multiplayer.get_remote_sender_id(), "You can't put things in here")
		return
	if fits:
		from_bag.take(at.y, to_bag.put(to.y, item, count))
	elif count == from_bag.counts[at.y]:
		# A different item: they change places.
		from_bag.items[at.y] = to_bag.items[to.y]
		from_bag.counts[at.y] = to_bag.counts[to.y]
		to_bag.items[to.y] = item
		to_bag.counts[to.y] = count
	_share(holder)
	if to_holder != holder:
		_share(to_holder)


@rpc("any_peer", "call_local", "reliable")
func _ask_to_send(holder: String, at: Vector2i, item: StringName, to_holder: String) -> void:
	var bag := _bag_with(holder, at, item)
	var peer_id := multiplayer.get_remote_sender_id()
	if bag == null or holder == to_holder or not can_reach(peer_id, to_holder):
		return
	if is_take_only(to_holder):
		_tell.rpc_id(peer_id, "You can't put things in here")
		return
	var count := bag.counts[at.y]
	var left := _add(to_holder, item, count)
	bag.take(at.y, count - left)
	_share(holder)
	_share(to_holder)
	if left > 0:
		_tell.rpc_id(peer_id, "No room for more")


@rpc("any_peer", "call_local", "reliable")
func _ask_to_take_all(holder: String) -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	var mine := _holder_of(peer_id)
	if not multiplayer.is_server() or holder == mine or not _bags.has(mine) or not can_reach(peer_id, holder):
		return
	var total_left := 0
	for bag in bags_of(holder):
		for slot in bag.items.size():
			if not bag.is_free(slot):
				var left := _add(mine, bag.items[slot], bag.counts[slot])
				bag.take(slot, bag.counts[slot] - left)
				total_left += left
	_share(holder)
	_share(mine)
	if total_left > 0:
		_tell.rpc_id(peer_id, "Your backpack is full")


@rpc("any_peer", "call_local", "reliable")
func _ask_to_fill_tank(holder: String) -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	var mine := _holder_of(peer_id)
	if not multiplayer.is_server() or not _tanks.has(holder) or not _bags.has(mine) or not can_reach(peer_id, holder):
		return
	var litres := 0
	for bag: Bag in bags_of(holder) + bags_of(mine):
		for slot in bag.items.size():
			litres += bag.counts[slot] if bag.items[slot] == FUEL else 0
	if litres == 0:
		_tell.rpc_id(peer_id, "You have no fuel. Look in fuel pumps")
		return
	# Only whole litres, because that is how they are counted in the bags.
	var went_in: float = _tanks[holder].call(float(litres))
	var used := floori(went_in + 0.001)
	_tanks[holder].call(used - went_in)
	_tell.rpc_id(peer_id, "The tank is full" if used == 0 else "%d l of fuel added" % used)
	for bag: Bag in bags_of(holder) + bags_of(mine):
		for slot in bag.items.size():
			if used > 0 and bag.items[slot] == FUEL:
				var from_here := mini(used, bag.counts[slot])
				bag.take(slot, from_here)
				used -= from_here
	_share(holder)
	_share(mine)


@rpc("any_peer", "call_local", "reliable")
func _ask_to_use(holder: String, at: Vector2i, item: StringName) -> void:
	var bag := _bag_with(holder, at, item)
	if bag == null or not Items.get_item(item).can_be_used_up():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	var leaves := Items.get_item(item).leaves
	bag.take(at.y, 1)
	# An empty bottle stays where the full one was, if it can.
	if not leaves.is_empty() and (bag.data.take_only or bag.put(at.y, leaves, 1) == 0):
		give(peer_id, leaves, 1)
	_share(holder)
	_use.rpc_id(peer_id, item)


@rpc("any_peer", "call_local", "reliable")
func _ask_to_boil() -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not _bags.has(_holder_of(peer_id)):
		return
	if FIRE.keys().any(func(item: StringName) -> bool: return count_of(peer_id, item) < FIRE[item]):
		_tell.rpc_id(peer_id, "You need wood and matches to make a fire")
		return
	var boiled := boil(peer_id)
	if boiled > 0:
		for item in FIRE:
			take(peer_id, item, FIRE[item])
		_tell.rpc_id(peer_id, "The water is safe to drink now")


@rpc("any_peer", "call_local", "reliable")
func _ask_to_fill_bottles() -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	var mine := _holder_of(peer_id)
	if not multiplayer.is_server() or not _bags.has(mine):
		return
	var filled := 0
	var has_empty := false
	for bag in bags_of(mine):
		for slot in bag.items.size():
			while not bag.is_free(slot) and not Items.get_item(bag.items[slot]).fills_into.is_empty():
				var empty := bag.items[slot]
				bag.take(slot, 1)
				if _add(mine, Items.get_item(empty).fills_into, 1) > 0:
					bag.put(slot, empty, 1)
					has_empty = true
					break
				filled += 1
	_share(mine)
	if filled > 0:
		_tell.rpc_id(peer_id, "Filled %d. Boil the water before you drink it" % filled)
	else:
		_tell.rpc_id(peer_id, "Your backpack is full" if has_empty else "You have no empty bottles")


@rpc("any_peer", "call_local", "reliable")
func _ask_to_drop_backpack(place: Vector3) -> void:
	var mine := _holder_of(multiplayer.get_remote_sender_id())
	if not multiplayer.is_server() or not _bags.has(mine) or is_empty(mine):
		return
	_add_pack(place, bags_of(mine))
	_bags[mine] = bags_of(mine).map(func(bag: Bag) -> Bag: return Bag.new(bag.data))
	_share(mine)


## The first one who looks inside decides what was in there.
@rpc("any_peer", "call_local", "reliable")
func _ask_to_search(holder: String) -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not _storages.has(holder) or not can_reach(peer_id, holder):
		return
	var storage := _storages[holder]
	if not _bags.has(holder):
		var bag := Bag.new(storage["kind"])
		for find: Dictionary in storage["roll"].call():
			var left := bag.add(find["item"], find["count"], true)
			bag.add(find["item"], left, false)
		_bags[holder] = [bag]
		_share(holder)
	storage["opened"] = _today()
	_open_storage.rpc_id(peer_id, holder)


@rpc("any_peer", "call_local", "reliable")
func _ask_to_drop(holder: String, at: Vector2i, item: StringName, count: int, place: Vector3) -> void:
	var bag := _bag_with(holder, at, item)
	if bag == null or count <= 0 or not _is_near(multiplayer.get_remote_sender_id(), place):
		return
	count = mini(count, bag.counts[at.y])
	bag.take(at.y, count)
	_share(holder)
	_lay_down(item, count, place)


@rpc("any_peer", "call_local", "reliable")
func _ask_to_pick_up(number: int) -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not _dropped.has(number):
		return
	var thing := _dropped[number]
	var holder := _holder_of(peer_id)
	if not _bags.has(holder) or not _is_near(peer_id, thing.global_position):
		return
	var left := _add(holder, thing.item, thing.count)
	if left < thing.count:
		_share(holder)
		if left == 0:
			_remove_dropped.rpc(number)
		else:
			_show_dropped.rpc(number, thing.item, left, thing.global_position)
	if left > 0:
		_tell.rpc_id(peer_id, "Your backpack is full")


## Only for the test menu.
@rpc("any_peer", "call_local", "reliable")
func _ask_to_give(item: StringName, count: int) -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	var holder := _holder_of(peer_id)
	if not multiplayer.is_server() or not OS.is_debug_build() or not _bags.has(holder) or not Items.has_item(item):
		return
	if _add(holder, item, count) > 0:
		_tell.rpc_id(peer_id, "Your backpack is full")
	_share(holder)


## Only for the test menu.
@rpc("any_peer", "call_local", "reliable")
func _ask_to_refill() -> void:
	if not multiplayer.is_server() or not OS.is_debug_build():
		return
	for holder in _storages:
		if _bags.has(holder):
			_empty_storage.rpc(holder)
	_tell.rpc_id(multiplayer.get_remote_sender_id(), "Everything can be searched again")


## From somebody who just joined.
@rpc("any_peer", "call_remote", "reliable")
func _ask_for_everything() -> void:
	if not multiplayer.is_server():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	for holder in _packs:
		_show_pack.rpc_id(peer_id, holder, _packs[holder].global_position)
	for holder in _bags:
		_receive_bags.rpc_id(peer_id, holder, _to_values(holder))
	for number in _dropped:
		var thing := _dropped[number]
		_show_dropped.rpc_id(peer_id, number, thing.item, thing.count, thing.global_position)


## The bag a player may use now, or null.
func _usable_bag(holder: String, at: Vector2i) -> Bag:
	if not multiplayer.is_server() or not can_reach(multiplayer.get_remote_sender_id(), holder):
		return null
	var bags := bags_of(holder)
	if at.x < 0 or at.x >= bags.size() or not bags[at.x].has_slot(at.y):
		return null
	return bags[at.x]


## The same, but only while the slot still has this item.
func _bag_with(holder: String, at: Vector2i, item: StringName) -> Bag:
	var bag := _usable_bag(holder, at)
	return bag if bag != null and not bag.is_free(at.y) and bag.items[at.y] == item else null


## Returns how many did not fit.
func _add(holder: String, item: StringName, count: int) -> int:
	for only_to_same: bool in [true, false]:
		for bag in bags_of(holder):
			count = bag.add(item, count, only_to_same)
	return count


## Starts with the last bag, which on a bike is the roll at the back.
func _add_to_back(holder: String, item: StringName) -> bool:
	var bags := bags_of(holder)
	bags.reverse()
	for bag in bags:
		if bag.add(item, 1, false) == 0:
			_share(holder)
			return true
	return false


func _take_from(holder: String, item: StringName, count: int) -> void:
	for bag in bags_of(holder):
		for slot in bag.items.size():
			if count > 0 and bag.items[slot] == item:
				var from_here := mini(count, bag.counts[slot])
				bag.take(slot, from_here)
				count -= from_here
	_share(holder)


## The bike that is close enough to pack things onto, or empty.
func _bike_near(peer_id: int) -> String:
	for holder in _tanks:
		if _is_near(peer_id, _places[holder].global_position, PACKING_REACH):
			return holder
	return ""


func _add_pack(place: Vector3, bags: Array[Bag]) -> void:
	var holder := "pack_%d" % _next_number
	_next_number += 1
	_show_pack.rpc(holder, place)
	_bags[holder] = bags
	_share(holder)


func _add_holder(holder: String, kinds: Array[BagData]) -> void:
	_bags[holder] = kinds.map(func(kind: BagData) -> Bag: return Bag.new(kind))
	_share(holder)


## Forgets what was in storages that nobody has visited for a while. The next one who looks
## inside finds something new.
func _refill_storages() -> void:
	for holder in _storages:
		if _bags.has(holder) and _today() - _storages[holder]["opened"] >= REFILL_DAYS \
				and not _is_anybody_near(_places[holder].global_position, REFILL_DISTANCE):
			_empty_storage.rpc(holder)


func _today() -> float:
	return days_passed.call() if days_passed.is_valid() else 0.0


func _is_anybody_near(place: Vector3, reach: float) -> bool:
	for peer_id: int in [multiplayer.get_unique_id()] + Array(multiplayer.get_peers()):
		if _is_near(peer_id, place, reach):
			return true
	return false


func _share(holder: String) -> void:
	if _packs.has(holder) and is_empty(holder):
		_remove_pack.rpc(holder)
		return
	_receive_bags.rpc(holder, _to_values(holder))
	_show_if_empty(holder)
	changed.emit(holder)


func _to_values(holder: String) -> Array:
	return bags_of(holder).map(func(bag: Bag) -> Array: return bag.to_values())


func _lay_down(item: StringName, count: int, place: Vector3) -> void:
	_show_dropped.rpc(_next_number, item, count, place)
	_next_number += 1


func _is_near(peer_id: int, place: Vector3, reach := REACH) -> bool:
	var player: Node3D = player_of.call(peer_id)
	return player != null and player.global_position.distance_to(place) < reach


func _holder_of(peer_id: int) -> String:
	return "player_%d" % peer_id


func _ground_below(place: Vector3) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			place + Vector3.UP * 1.0, place + Vector3.DOWN * 2.5, 1))
	return hit.get("position", place)


func _on_ride_started(peer_id: int, seat: Node3D, _holds: Array[Node3D]) -> void:
	if peer_id == multiplayer.get_unique_id():
		for holder in _places:
			# The bags are attached to the same part of the bike as the seat.
			if _places[holder].get_parent() == seat.get_parent():
				_riding = holder


func _on_ride_ended(peer_id: int, _exit: Transform3D) -> void:
	if peer_id == multiplayer.get_unique_id():
		_riding = ""


func _on_session_started(is_host: bool) -> void:
	if is_host:
		_on_player_joined(1)
	else:
		_ask_for_everything.rpc_id(1)


func _on_player_joined(peer_id: int) -> void:
	if multiplayer.is_server():
		_add_holder(_holder_of(peer_id), [BACKPACK])


## Whoever leaves puts down what they had, so that it is not lost for the others.
func _on_player_left(peer_id: int) -> void:
	var holder := _holder_of(peer_id)
	var player: Node3D = player_of.call(peer_id)
	if multiplayer.is_server() and player != null:
		for bag in bags_of(holder):
			for slot in bag.items.size():
				if not bag.is_free(slot):
					var aside := Vector3.FORWARD.rotated(Vector3.UP, slot * 2.4) * (0.4 + slot * 0.08)
					_lay_down(bag.items[slot], bag.counts[slot], _ground_below(player.global_position + aside))
	_bags.erase(holder)


# --- Saving -------------------------------------------------------------------------

## Everything but the backpacks of the players, which are saved with each player. A storage
## that nobody has opened is left out, because nobody knows yet what is in it.
func _world_to_values() -> Dictionary:
	var bikes := {}
	var storages := {}
	var packs := []
	for holder in _bags:
		if _tanks.has(holder):
			bikes[holder] = _to_values(holder)
		elif _storages.has(holder):
			storages[holder] = { "opened": _storages[holder]["opened"], "bags": _to_values(holder) }
		elif _packs.has(holder):
			packs.append({ "place": _packs[holder].global_position, "bags": _to_values(holder) })
	var dropped := _dropped.values().map(func(thing: DroppedItem) -> Dictionary:
		return { "item": thing.item, "count": thing.count, "place": thing.global_position })
	return { "bikes": bikes, "storages": storages, "packs": packs, "dropped": dropped }


## A bike or a storage that the map no longer has is left out.
func _world_from_values(values: Dictionary) -> void:
	var bikes: Dictionary = values.get("bikes", {})
	for holder: String in bikes:
		if _tanks.has(holder):
			_bags[holder] = _from_values(bikes[holder])
			_share(holder)
	var storages: Dictionary = values.get("storages", {})
	for holder: String in storages:
		if _storages.has(holder):
			_storages[holder]["opened"] = storages[holder]["opened"]
			_bags[holder] = _from_values(storages[holder]["bags"])
			_share(holder)
	for pack: Dictionary in values.get("packs", []):
		_add_pack(pack["place"], _from_values(pack["bags"]))
	for thing: Dictionary in values.get("dropped", []):
		if Items.has_item(thing["item"]):
			_lay_down(thing["item"], thing["count"], thing["place"])


## What is in one player's backpack, for their own save file.
func backpack_to_values(peer_id: int) -> Array:
	return _to_values(_holder_of(peer_id))


func backpack_from_values(peer_id: int, values: Array) -> void:
	_bags[_holder_of(peer_id)] = _from_values(values)
	_share(_holder_of(peer_id))


func _from_values(values: Array) -> Array[Bag]:
	var bags: Array[Bag] = []
	for bag: Array in values:
		bags.append(Bag.from_values(bag))
	return bags


# --- From the host ------------------------------------------------------------------

@rpc("authority", "call_remote", "reliable")
func _receive_bags(holder: String, values: Array) -> void:
	_bags[holder] = _from_values(values)
	_show_if_empty(holder)
	changed.emit(holder)


@rpc("authority", "call_local", "reliable")
func _open_storage(holder: String) -> void:
	_screen.open(holder)


## Nobody knows what is inside any more.
@rpc("authority", "call_local", "reliable")
func _empty_storage(holder: String) -> void:
	_bags.erase(holder)
	_show_if_empty(holder)
	changed.emit(holder)


## The text at a storage says so when somebody has already taken everything.
func _show_if_empty(holder: String) -> void:
	if not _storages.has(holder):
		return
	var title: String = _storages[holder]["kind"].display_name
	var was_emptied := _bags.has(holder) and is_empty(holder)
	(_places[holder] as Interactable).text = title + " (empty)" if was_emptied else "Search " + title.to_lower()


## Shows items on the ground, or changes how many there are.
@rpc("authority", "call_local", "reliable")
func _show_dropped(number: int, item: StringName, count: int, place: Vector3) -> void:
	if not _dropped.has(number):
		var thing := DroppedItem.new()
		_dropped[number] = thing
		add_child(thing)
		thing.global_position = place
		thing.picked_up.connect(func() -> void: _ask_to_pick_up.rpc_id(1, number))
	_dropped[number].show_item(item, count)


@rpc("authority", "call_local", "reliable")
func _remove_dropped(number: int) -> void:
	if _dropped.has(number):
		_dropped[number].queue_free()
		_dropped.erase(number)


@rpc("authority", "call_local", "reliable")
func _show_pack(holder: String, place: Vector3) -> void:
	var pack: Node3D = DROPPED_PACK.instantiate()
	_packs[holder] = pack
	_places[holder] = pack
	add_child(pack)
	pack.global_position = place
	(pack.get_node("Handle") as Interactable).used.connect(func(_peer_id: int) -> void: _screen.open(holder))


## Gone once everything is out of it.
@rpc("authority", "call_local", "reliable")
func _remove_pack(holder: String) -> void:
	if _packs.has(holder):
		_packs[holder].queue_free()
		_packs.erase(holder)
		_places.erase(holder)
		_bags.erase(holder)
		changed.emit(holder)


@rpc("authority", "call_local", "reliable")
func _use(item: StringName) -> void:
	used.emit(Items.get_item(item))


@rpc("authority", "call_local", "reliable")
func _tell(text: String) -> void:
	Events.player_told.emit(text)
