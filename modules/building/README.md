# building

Tent, shelters and garden plots.

Part of: Player side.

Step 5 added the tent. Shelters follow in Step 8.

Test scene: `test/tent_test.tscn` (F6), with flat ground, a gentle and a steep slope, a pool and a bike. The tent is in your backpack.

## Controls

Double click the tent in your backpack or in the bags of a bike. You then see where it would stand: green when it fits, red when it does not, with the reason below.

| Key | While choosing a place |
| --- | --- |
| Left click or E | Put it down |
| Mouse wheel | Turn it |
| Right click or Esc | Stop |

At the tent, E sleeps, and F packs it up: onto a bike within 8 m, or else into your backpack.

## How it works

- `placed_things.gd` keeps everything that players put down. The player picks the place, the host takes the item and puts the thing there, and everybody sees it. The ground may slope 20 degrees at most (`STEEPEST`).
- It does not know the other modules. `game/level.gd` sets `player_of`, `take_item`, `pack_item` and `water_height`, and listens to `slept_in`, `put_down` and `changed`.
- Sleeping is in `game/level.gd`: until 7:00 when that is 3 to 13 hours away, or else for 8 hours. You wake up at the last tent you put down or slept in after dying, even when it has been packed up since.

## Add something to put down

1. Make a scene in `things` with `placed_thing.gd` on its root, a `StaticBody3D` with its origin on the ground in the middle. Set its `size`.
2. Give it the children it needs: `Pack` (an `Interactable`) to pack it up again, and `Bed` (an `Interactable`) with `WakeUp` (a `Marker3D`) to sleep in it.
3. Name that scene in `placed_scene` of its item.

It can then be put down, packed up and saved by itself.
