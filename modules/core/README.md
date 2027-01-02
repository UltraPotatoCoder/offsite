# core

Shared events, the item list, save files and the test menu list. Every other module may use it. Change it only after both of you agree.

Part of: Shared base.

`Events`, `Items`, `SaveGame` and `TestMenu` are available everywhere. Test scene: `tests/core_check.tscn`.

## Something to use with E

Add an `Interactable` with a `CollisionShape3D` that covers where the player can use it from, set its `text`, and connect `used`. The player finds it and shows the text by itself. It uses E unless you set another `action`. Set `enabled` to false while it can't be used. The motorcycle has one called `Reach`, and `modules/player/test/player_test.gd` has a door.

```gdscript
$Handle.used.connect(func(peer_id: int) -> void: _ask_to_open.rpc_id(1))
```

`used` is only sent on the PC of the player who pressed E. Ask the host from there when the others have to see it too.

`FlyCamera` is a camera to look around with in test scenes.
