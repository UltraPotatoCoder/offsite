# OffSite

A co-op motorcycle survival game, five years after people. Made with **Godot 4.8** (standard version, not .NET).

**Joining the project?** Start with [docs/joining.md](docs/joining.md). What is built and decided is in [docs/briefing.md](docs/briefing.md), and what is planned, by whom, is in [docs/plan.md](docs/plan.md).

## Open it

1. Clone this repository with [GitHub Desktop](https://desktop.github.com) or git. Models and textures are stored in Git LFS, which GitHub Desktop handles for you. GitHub's "Download ZIP" leaves them out.
2. In Godot 4.8, choose **Import** and pick `project.godot`.

## Play it

- **F5** starts the game straight away, as the host. It continues your world, or starts a new one when there is none.
- **Two players on one PC:** in **Debug > Customize Run Instances**, turn on multiple instances and set 2. After that F5 opens two windows, and the second one joins the first by itself.
- **Two PCs on the same home network:** one player presses F5 and reads out the address in the top left. The other presses F5, then **Esc > Save and leave**, types that address and presses **Join**. Allow Godot through the Windows firewall if it asks.
- **F6** plays the scene that is open, such as `modules/world/test/world_test.tscn`.

WASD moves, Shift runs, the mouse looks around, Space jumps and climbs low walls, Ctrl crouches, E uses things and gets on and off a motorcycle, C stands up on it, V steps through three camera distances and first person, Tab opens your backpack, F opens the bags of a bike, M opens the map, Esc opens the menu and F1 opens the test menu.

In the backpack, double click something to eat, drink, use or put it down. In a river, E drinks and F fills your empty bottles. River water makes you sick until you boil it, with the button in the backpack. At your tent, E sleeps and F packs it up.

The game saves by itself every minute, when you sleep, and when you leave or close the window. **Esc > Save** does it at once. Stopping the game with F8 or the stop button in Godot loses what happened since the last save. To start over, choose **Esc > Save and leave**, then **New game** twice. Your old world is renamed, not deleted. Saves are in `%APPDATA%\Godot\app_userdata\OffSite\saves`.

To look around the map quickly, press **G** to fly: Space goes up, Ctrl down, and Shift is very fast. The test menu jumps to every biome and corner, and has a slider for the time of day.

## Modules

Each part of the game is a folder in `modules`. `game` only puts them together, and `addons` holds other people's add-ons.

| Module | What it does | Part of |
| --- | --- | --- |
| [core](modules/core) | Shared events, the item list, save files and the test menu list. Every other module may use it. Change it only after both of you agree. | Shared base |
| [net](modules/net) | Hosting, joining, leaving, and who is connected. | Shared base |
| [ui](modules/ui) | Menus and bars. | Shared base |
| [art](modules/art) | Models, materials, textures and shaders. | Shared base |
| [player](modules/player) | Movement, camera, health, food and water. | Player side |
| [motorcycle](modules/motorcycle) | Riding, parts, paint and the dashboard. | Player side |
| [inventory](modules/inventory) | Backpack, bike luggage, storage boxes and the inventory screen. | Player side |
| [crafting](modules/crafting) | Recipes, campfire and workbench. | Player side |
| [building](modules/building) | Tent, shelters and garden plots. | Player side |
| [weapons](modules/weapons) | Guns, bullets and damage. | Player side |
| [world](modules/world) | Terrain, rivers, roads and loading the map in pieces. | World side |
| [climate](modules/climate) | Day and night, weather and seasons. | World side |
| [places](modules/places) | Landmarks and loot spots. | World side |
| [animals](modules/animals) | Wildlife, traps and fish. | World side |
| [npcs](modules/npcs) | Traders and gangs. | World side |
| [outposts](modules/outposts) | Camps, towns and raids. | World side |

### Rules

- A module does not call another module. It emits a signal on `Events` in core, and others listen. The `core` module is there for everyone to use, and only `game` puts modules together.
- Items, recipes, animals, guns and bikes are data files. To add an item, duplicate a file in `modules/core/items/data` and give it a new `id`.
- To add a button to the F1 test menu, call `TestMenu.add_button(self, "My module", "What it does", my_function)`. `TestMenu.add_slider` adds a slider.
- Every commit comes with a short note in [handoff](handoff), and everyone reads the others' notes before working. [CLAUDE.md](CLAUDE.md) has all the rules for working together.

## Checks

`tests/run_all.sh` runs the automatic checks, including riding, falling and real co-op sessions without windows. It needs `godot` on the path, or `GODOT=/path/to/godot`.

`tests/map_check.tscn` needs a graphics card, so run it by itself after changing the map. It flies from edge to edge, visits every biome and corner, and fails if anything freezes, a river is blocked, or a place runs below 60 frames per second:

```
godot --path . --resolution 1920x1080 res://tests/map_check.tscn
```

## Make a Windows build

In Godot, choose **Project > Export > Windows > Export Project**. It goes into `build/windows`, which is not stored in GitHub. The game starts on the menu there. `OffSite.exe -- --play` skips it, like F5 does. Terrain3D prints one error about `get_version` while exporting from the command line. It does no harm.

## Add-ons

| Add-on | Version | Step 0 result |
| --- | --- | --- |
| [Terrain3D](https://github.com/TokisanGames/Terrain3D) | 1.1.0 | Kept, Windows and Linux files only. Checked in 4.8 on Windows with a graphics card. |
| [Godot Motion Blur](https://github.com/sphynx-owner/Godot-Motion-Blur-Addon) | commit a334825 | Kept, supports 4.8 since December 2026 |
| [Easy Compositor](https://github.com/sphynx-owner/Easy-Compositor-Addon) | commit 96a6a56 | Kept, needed by the motion blur |
| [GodotSteam](https://codeberg.org/godotsteam/godotsteam) | 4.24 | Loads in 4.8 and includes the multiplayer part. Not added yet, because Step 16 is the first to use it. Real Steam invites are untested. |
