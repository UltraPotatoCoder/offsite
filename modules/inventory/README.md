# inventory

Backpack, bike luggage and storage boxes.

Part of: Player side.

Step 2b added the backpack and the bike bags, and Step 4 the things to search. Bigger bags follow in Step 7. Try it in the game (F5): the F1 test menu gives you items.

## Controls

| Key | What it does |
| --- | --- |
| Tab | Open or close your backpack |
| F | Open or close the bags of a bike. You have to stand right beside it, or ride it |
| E | Search a box, shelf, car or fuel pump, or take something from the ground |
| Drag | Move to another slot. The same items stack, and different ones change places |
| Drag outside the bags | Drop it on the ground |
| Shift + click | Send it to the other side, when bike bags or something you search are open |
| Right click | Split a stack in half |

## How it works

- `inventories.gd` keeps everything that is carried or lies on the ground. Only the host changes it. Players ask, the host checks that they are close enough and that the item is still there, and everybody gets the result. So two players can use the same bags without losing or doubling anything.
- `bag.gd` is one bag with its contents. How big it is comes from a file in `bags`.
- `inventory_screen.gd` and `inventory_slot.gd` only show it and ask for changes.
- Something to search is called a storage here. The host rolls what is inside when somebody opens it for the first time. You can only take things out. 3 game days after the last visit it is filled again, once nobody is within 150 m. The constants at the top of `inventories.gd` set both, and **F1 > Loot > Refill everything** does it at once.
- **Fill the tank**, below the bags of a bike, pours in the fuel from those bags and your backpack. Fuel is an item that counts litres, 5 to a slot.
- `bike_bags.tscn` is what you see on the bike, with the list of bags it starts with.
- Whoever leaves the game puts down what they had. Nothing is saved yet when the host stops.

## Add a bigger bag

1. Duplicate a file in `bags`, give it a new `id` that is the same as the file name, and set `slots`.
2. On the host, call `change_bag`. Everything inside moves along. It returns false and changes nothing if the new bag is too small for it.

```gdscript
inventories.change_bag("player_1", 0, preload("res://modules/inventory/bags/big_backpack.tres"))
```

A holder is `player_` with the peer id, `bike_` with the name of the bike, or `storage_` with its place in the scene. Bags are numbered from 0: on the bike left, right and roll.
