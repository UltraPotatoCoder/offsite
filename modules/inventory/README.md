# inventory

Backpack, bike luggage and storage boxes.

Part of: Player side.

Step 2b added the backpack and the bike bags, Step 4 the things to search, and Step 5 using what you carry. Bigger bags follow in Step 7. Try it in the game (F5): the F1 test menu gives you items.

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
| Double click | Eat, drink or use it, or put it down in the world |

## How it works

- `inventories.gd` keeps everything that is carried or lies on the ground. Only the host changes it. Players ask, the host checks that they are close enough and that the item is still there, and everybody gets the result. So two players can use the same bags without losing or doubling anything.
- `bag.gd` is one bag with its contents. How big it is comes from a file in `bags`.
- `inventory_screen.gd` and `inventory_slot.gd` only show it and ask for changes.
- Something to search is called a storage here. The host rolls what is inside when somebody opens it for the first time. You can only take things out. 3 game days after the last visit it is filled again, once nobody is within 150 m. The constants at the top of `inventories.gd` set both, and **F1 > Loot > Refill everything** does it at once.
- **Fill the tank**, below the bags of a bike, pours in the fuel from those bags and your backpack. Fuel is an item that counts litres, 5 to a slot.
- `bike_bags.tscn` is what you see on the bike, with the list of bags it starts with.
- **Boil the water**, below your backpack, costs 1 wood and 1 matches (`FIRE`) and makes all river water in your backpack safe. It is a stand-in until Step 6 brings campfires.
- When a player dies, their backpack stays there as a pack, with everything in it. Anybody can empty it, and then it disappears.
- Whoever leaves the game puts down what they had.
- The host saves what is in the bags on bikes, in the places somebody has searched, and on the ground. What an item can do is in its file, see [core](../core). A new item is saved by itself.

## Add a bigger bag

1. Duplicate a file in `bags`, give it a new `id` that is the same as the file name, and set `slots`.
2. On the host, call `change_bag`. Everything inside moves along. It returns false and changes nothing if the new bag is too small for it.

```gdscript
inventories.change_bag("player_1", 0, preload("res://modules/inventory/bags/big_backpack.tres"))
```

A holder is `player_` with the peer id, `bike_` with the name of the bike, `storage_` with its place in the scene, or `pack_` with a number. Bags are numbered from 0: on the bike left, right and roll.

## Use it from another part of the game

These work on a player's backpack. Call them on the host, and connect them in `game/level.gd`, because modules don't call each other.

| Function | What it does |
| --- | --- |
| `count_of(peer_id, item)` | How many they have |
| `take(peer_id, item, count)` | Takes them. Returns false and takes nothing when there are not enough |
| `give(peer_id, item, count)` | Gives them. What does not fit lands on the ground |
| `boil(peer_id)` | Turns every item with `boils_into` into that, for free. A campfire can call it |
| `take_to_place(peer_id, item)`, `pack_up(peer_id, item)` | The same for something you put down in the world. They also use a bike within 8 m |
