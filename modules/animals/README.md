# animals

Wildlife, traps and fish.

Part of: World side.

The animal part of Step 10: deer and rabbits that roam and run away, and wolves that hunt in packs. Hunting, meat, snares and fishing come later, and no gun can hurt them yet.

Test scene: `test/animal_test.tscn` (F6). 1, 2 and 3 bring deer, rabbits and wolves, and a left click hurts the animal you look at.

`test/animal_check.tscn` checks them without a window, in a few seconds:

```
godot --headless --fixed-fps 60 res://modules/animals/test/animal_check.tscn
```

## How it works

- `wildlife.tscn` holds all animals. It keeps some around every player, and takes them away when everybody is far. Nothing is saved, because new ones appear by themselves.
- The host decides everything and sends it ten times a second. The other PCs only show it.
- Animals don't use solid ground, which only exists around each PC's own player. They read the height of the land. They do see walls, rocks and trees that are solid on the host's PC.
- `animal.gd` is the behaviour: graze, roam, watch, flee, hunt and dead.
- `animal_body.gd` builds the model from the numbers in an `AnimalShape` and moves its legs.

## A new animal

Duplicate a file in `data`, give it a new `id`, and add it to **Kinds** in `wildlife.tscn`. `fears` and `hunts` hold the ids of other animals, or `player`. An animal with both runs from the first and attacks the second.

## Pieces to reuse

Everything in `parts` knows nothing about animals, so gangs, traders and guards can be made of it too. They are in this folder until both of us agree on a shared place for them.

| Piece | What it does |
| --- | --- |
| `GroundMover` | Walks its parent over the land, around water, cliffs and walls |
| `Senses` | Sees and hears, and finds the nearest one it cares about |
| `SenseTarget` | Somebody who can be noticed: what they are, where, and how loud |
| `Life` | Health, getting hurt and dying |
| `Strike` | A hit at close range, with a wind-up and a pause |
| `Herd` | A group that stays together and warns each other |
| `AreaSpawner` | Keeps groups of anything around the players |
| `Surroundings` | What the others ask about the land |

## Connecting it to the game

Not done yet, because Step 5 is changing `game/`. Add `wildlife.tscn` to `level.tscn` as `Wildlife`, and this to `level.gd`:

```gdscript
# In _ready:
$Wildlife.around.ground_height = _world.ground_height
$Wildlife.around.water_height = _world.water_height
$Wildlife.around.ground_kind = _world.ground_kind
$Wildlife.players = _noticeable_players


## Every player, and from how many metres animals hear them.
func _noticeable_players() -> Array[SenseTarget]:
	var found: Array[SenseTarget] = []
	for player: CapsulePlayer in _players.get_children():
		var noise := 4.0 if player.stance == CapsulePlayer.Stance.CROUCH else 15.0
		found.append(SenseTarget.new(&"player", player.peer_id, player.global_position, noise))
	# A rider is where the bike is.
	for bike: Motorcycle in get_tree().get_nodes_in_group(Motorcycle.GROUP):
		for target in found:
			if target.id == bike.rider_id:
				target.place = bike.global_position
				target.noise = 70.0
	return found
```

`Wildlife.player_bitten(peer_id, damage, from)` is sent on the host when a wolf bites. The player module needs a way to get hurt by it. Until then wolves bite without doing damage.
