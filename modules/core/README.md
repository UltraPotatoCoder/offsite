# core

Shared events, the item list, save files and the test menu list. Every other module may use it. Change it only after both of you agree.

Part of: Shared base.

`Events`, `Items`, `SaveGame` and `TestMenu` are available everywhere. Test scene: `tests/core_check.tscn`.

## Something to use with E

Add an `Interactable` with a `CollisionShape3D` that covers where the player can use it from, set its `text`, and connect `used`. The player finds it and shows the text by itself. It uses E unless you set another `action`. Set `enabled` to false while it can't be used, and `goes_last` on something large that other things can be in, such as a river. The motorcycle has one called `Reach`, and `modules/player/test/player_test.gd` has a door.

```gdscript
$Handle.used.connect(func(peer_id: int) -> void: _ask_to_open.rpc_id(1))
```

`used` is only sent on the PC of the player who pressed E. Ask the host from there when the others have to see it too.

## What an item can do

An item is a file in `items/data`. Besides its name, stack and weight, these fields decide what a double click in the bags does. `item_data.gd` explains each one.

| Field | What it does |
| --- | --- |
| `food`, `water`, `heals` | Eating, drinking or using it fills that bar, each up to 100. With one of these set, it can be used up |
| `sickness` | How many seconds it makes you sick |
| `leaves` | The item that stays behind, such as the empty bottle |
| `boils_into` | What boiling makes of it |
| `fills_into` | What filling it at a river makes of it |
| `placed_scene` | What stands in the world once it is put down. See [building](../building) |

## Save something

Only the host saves. A module adds its own part of the world with a section. It is written and read by itself from then on:

```gdscript
func _ready() -> void:
	SaveGame.register_section(&"weather", _to_values, _from_values)

func _exit_tree() -> void:
	SaveGame.unregister_section(&"weather")
```

`_to_values` returns a Dictionary. `_from_values` gets it back, or an empty one from a save that is older than the section. Vectors and transforms survive, objects do not. Use names and item ids that never change, not peer ids.

- A save is a folder in `user://saves`. `world.json` has the sections, and `players/<id>.json` has one player each. `SaveGame.my_id()` is that id. It stays the same on a PC.
- Each file has a `.bak` from the save before it, which is used when the file is gone or broken.
- `game/level.gd` decides when to save, and what belongs to a player.
- `SaveGame.slot` is the save in use. Only the main scene sets it, so checks and test scenes never touch a real save.

## Tell the player something

`Events.player_told.emit("The tank is full")` shows a short line on the screen of this PC.

`FlyCamera` is a camera to look around with in test scenes.
