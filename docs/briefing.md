# OffSite: briefing

What the game is, how it is built, what is in it now, what Tyrone decided, and what is unproven. It is for both developers and their Claudes.

- What is planned is in the [plan](plan.md): every step with its tests, [who builds what and how far it is](plan.md#progress), the [open co-op items](plan.md#open-co-op-items), and the [art](plan.md#art-style) and [graphics](plan.md#graphics) rules.
- The rules for working together are in [CLAUDE.md](../CLAUDE.md), and the details of each module in its own README.
- None of that is repeated here.
- Where this file and the code disagree, the code is right, and this file needs correcting.

## What the game is

A motorcycle survival game with no ending, for Windows. You are a nomad crossing a huge map, five years after most people died, while nature takes the world back. You ride, search places, survive, craft, upgrade the bike, build bases, and meet traders and gangs. It is planned for 1 to 4 players in co-op, with one player hosting, and later for servers with about 30 players.

**Look:** painted and chunky, not realistic. Read [Art style](plan.md#art-style) and [Graphics](plan.md#graphics) before you make models, materials or effects.

**Target:** 60 frames per second at 1080p on an NVIDIA RTX 3060 Laptop with 6 GB of graphics memory.

**Who owns what:** each person takes a side and owns its modules. Who takes which is not decided yet. Until it is, the [progress table](plan.md#progress) and the handoff notes say who works where.

| Side | Modules | Owner |
| --- | --- | --- |
| Player side | player, motorcycle, inventory, crafting, building, weapons | Not decided |
| World side | world, climate, places, animals, npcs, outposts | Not decided |
| Shared | core, net, ui, art, and the `game` folder | Both |

## How it is built

Godot 4.8, standard version (not .NET), GDScript, Forward+ renderer, Jolt physics. Large files are in Git LFS, except in `addons`.

| Place | What is there |
| --- | --- |
| `game/main.tscn` | Starts the game: menu, health bar, messages, and the level while a session runs |
| `game/level.gd`, `level.tscn` | The one place that connects modules to each other |
| `modules/<name>/` | One folder per part of the game, with a README, and usually a `test/` scene to run with F6 |
| `tests/` | Automatic checks |
| `handoff/` | A note for every commit, and `read.sh` to print them |
| `docs/` | This briefing, the [plan](plan.md), and the guide for [joining](joining.md) |
| `addons/` | Terrain3D 1.1.0, Godot Motion Blur, Easy Compositor |

`animals`, `crafting`, `npcs`, `outposts` and `weapons` hold only a README so far.

**How modules talk.** They emit signals on `Events` (`modules/core/events.gd`) and others listen. When a module needs something from another, `game/level.gd` passes it in, often as a `Callable`. For example, it sets `Motorcycle.water_height = _world.water_height`. Follow that pattern.

**Available everywhere (autoloads):**
- `Events`: the shared signals. Add one only when something uses it.
- `Items`: every item, loaded from `modules/core/items/data/*.tres`.
- `SaveGame`: saving. A module calls `register_section(name, writer, reader)`, as the [core README](../modules/core/README.md#save-something) shows.
- `TestMenu`: buttons and sliders in the F1 menu, with `add_button` and `add_slider`.
- `Net`: hosting, joining and leaving, over Godot's ENet on UDP port 24565, for up to 4 players.

**Content is data files:**
- **Item:** duplicate a file in `modules/core/items/data` and give it a new `id`. Ids are unique, lowercase and never change, because saves refer to them. Fields in the same file say what it does when you eat, drink, boil or fill it.
- **Something to put down in the world:** a scene in `modules/building/things`, named in the item's `placed_scene`. It is then placed, packed up and saved by itself.
- **Bag or container size:** a file in `modules/inventory/bags`, named after its `id`.
- **Loot list:** a file in `modules/places/loot`.
- **Motorcycle:** a file in `modules/motorcycle/data`, plus a scene that inherits `motorcycle.tscn`.

**Something to use with E:** add an `Interactable` (in core) with a collision shape, set its `text`, and connect `used`. The signal fires only on the PC of the player who pressed the key.

**Save format:** a folder in `user://saves/` with `world.json`, which has one section per module, and `players/<id>.json` with one player each. Each is JSON with a header (`format`, `version`, `game_version`, `saved_at`). Godot types survive, objects are never stored, and only the host saves. Raise `VERSION` in `save_file.gd` and convert old files in `_upgrade` when the layout changes.

Saved now: the time, each bike with its fuel and bags, places that were searched, things on the ground, tents, and the host's own player. A step that adds something lasting adds it to the save too.

**Who decides what in co-op:**

| What | Who decides |
| --- | --- |
| Your own walking and riding | Your PC, then sent to the others |
| Your own health, food and water | Your PC. The host hurts a player with `hurt(amount)`, for example with a bite |
| Who rides a bike, items, loot, tents, saving, and later crafting and building | The host |
| Later: animals, gangs, traders, bullet hits | The host |
| Time of day, and later weather and season | The host sends it |
| Dust, tracks, leaves, ragdoll limbs, camera | Each PC for itself |

**Code style:** match the existing files. Typed GDScript, tabs, LF line endings, `##` comments that explain in plain words, and settings as constants or exported values with a comment.

## Generated files

These files are made by scripts. The Godot ones run with `godot --path . --script res://<script>`.

| Generated | Script |
| --- | --- |
| `modules/world/data/` (land, rivers, roads, plants) | `modules/world/build/build_map.gd`, from the plan in `layout.gd` and the shapes in `terrain.comp` |
| `modules/world/bridges.tscn` | `modules/world/build/build_bridges.gd` |
| `modules/places/home_valley.tscn`, `city.tscn` | `modules/places/build/build_places.gd` |
| Ground, plants and structures in `modules/art/` | The scripts in `modules/art/build/` |
| `rally_bike.glb`, `survivor.glb` | The Python scripts beside them, with Blender 5.3 |
| `modules/world/map_picture/map.jpg` | `modules/world/map_picture/build/draw_map.sh` |

After a map change, run the map, bridges and places scripts in that order, with the game closed. They need a graphics card. Only the owner of the world side should do this, because it rewrites many large files.

**Traps**
- In `world.tscn`, keep `vertex_spacing` as the first property of the Terrain and `data_directory` as the last. Terrain3D 1.1.0 crashes while loading in any other order.
- Terrain3D crashed when drawing on a machine without a graphics card.
- Terrain3D makes solid ground around one target only. Each PC handles its own player and bike. Host-run animals and gangs will have to read `World.ground_height()` instead.
- The ground's depth is only visual. Wheels and feet follow the smoother ground below.

## What is built (Steps 0 to 5)

**World:** 16 x 16 km, with the middle at 0, 0, the sea at height 0, and north at -Z. Seven biomes: green valley (start), pine mountains, desert, canyons, wetland, snow mountains and a ruined city about 2 km west of the start. Rivers, roads, dirt tracks and bridges. Trees, rocks and grass load around the player. Day and night, where a day lasts 48 real minutes. Dust and tyre marks that differ per ground. Outside the start area and the city there are no buildings yet.

**Player:** walk, run, crouch, jump, climb walls of 0.45 to 1.7 m, and swim on the surface (no diving). Health bar, ragdoll falls, and fall damage of at most 35 of 100. Each piece of clothing is its own node, ready for gear.

**Motorcycle:** one tall rally bike with its own physics, not Godot's vehicle body. It has 12 types of ground with their own grip, a speed and fuel dashboard, and a 12 litre tank that lasts about 12 minutes at full throttle. On an empty tank you can only push it along at walking speed. Top speed is 30 m/s (108 km/h).

**Inventory:** a 12-slot backpack, two side bags of 8 slots and a rear roll of 6. Move, stack, split, drop and pick up. `change_bag` swaps in another size and keeps the contents.

**Loot:** 24 kinds of item. Five first places near the start: fuel station, water tower, house, farm and a roadside lorry wreck. Wrecked cars, vans and buses can be searched too, also in the city. Containers refill after 3 game days once nobody is within 150 m. Fuel you find can go in the tank.

**Survival:** food and water bars that last 60 and 40 real minutes, and slow damage at 0. Cans, drinks, bandages and painkillers work. You can drink from rivers and fill empty bottles there, but river water makes you sick until it is boiled, with a button in the backpack that costs 1 wood and 1 matches. A new world starts with 3 cans of food and a water bottle in the backpack, and a small tent and half a tank of fuel on the bike.

**Tent:** put it down on ground that is flat enough, sleep in it until 7:00 or for 8 hours, and pack it onto the bike.

**Dying:** your backpack stays where you died, and the map shows it. You wake up at the last tent you put down or slept in, or at the start, with 60 health.

**Saving:** every minute, after sleeping and dying, with **Esc > Save**, and when you leave or close the window. There is one world. New game puts the old one aside.

**Map screen:** the whole map, with your position and direction, the bike when you are not on it, your tents, and backpacks left behind.

The keys are in the [README](../README.md#play-it).

## Decisions and known gaps

### What Tyrone decided
Do not undo these without asking Tyrone.

- **Two-player features wait until Step 16**, in the list of [open co-op items](plan.md#open-co-op-items), but everything is built with a second player in mind. Use the table under [How it is built](#how-it-is-built), so co-op can be added without a rebuild.
- **Bike feel:** turn tightly but lean little. The bike leans, and the rider stays more upright: at most 5 degrees when slow and 10 when fast.
- **Slip:** the back wheel slides gradually, never on or off. Standing up gives more grip and stability.
- **Wobble:** very small, only the back wheel and tail, only on sand and snow, only while sitting, at high speed.
- **Water:** puddles and shallow crossings slow the bike. Deep water stops it.
- **Camera:** third person is the default, with three distances and then first person.
- **Tyre marks:** faint on grass and rock, clear on dirt, sand and other soft ground.
- **Bike bags:** F opens them only from right beside the bike, or while riding.
- **Falls:** ragdoll with slight damage. Gear will reduce it later.
- **Bags must be upgradable:** bigger backpacks and cargo bags come later.
- **Crafting starts simple.**
- **The map on M** uses the drawn map picture Tyrone liked.

### What is not proven
- Tyrone has played the version with Steps 1 to 4 and had no complaints so far, but has not approved them as Done.
- `tests/run_all.sh` has one old failure: "nobody falls off on the hills" in the bike check. Everything else passed, says Flows's note of 2 January, which ran it on Steps 0 to 4 plus the animals. On Windows, use Git Bash with `GODOT` set to the Godot program.
- Step 5 has not been played. Its code loads without errors, and a script went through its rules without a picture, including saving and loading. `tests/run_all.sh` has not been run since, and `tests/core_check.gd` was changed for it.
- `tests/map_check.tscn` needs a graphics card and a window. Run it after map changes.
- Playing from two different PCs has never been tested.
- The frame rate has not been measured since Steps 3 and 4. Watch the city, and look for grass coming through floors.
- An earlier version threw the rider off when standing on dirt. The cause was never found.

### What is missing
- A friend's character and backpack are not saved, only the host's. See the [open co-op items](plan.md#open-co-op-items).
- Tools and materials can be carried but not used, except fuel, and wood and matches for boiling water.
- Items have no pictures, and there is no sound.
- Round parts of older models, such as poles, barrels and tree trunks, are inside out: you see their far inner side. `modules/art/mesh_kit.gd` is fixed, so running their build scripts again repairs them. Nobody has done that yet.
- Motion blur works in its test scene, but is not in the game.
