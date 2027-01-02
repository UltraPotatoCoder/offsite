# OffSite: briefing

What the game is, what is built, what Tyrone decided, what is unproven, and what comes next. It is for both developers and their Claudes.

- The rules for working together are in [CLAUDE.md](../CLAUDE.md), and the details of each module in its own README. They are not repeated here.
- Where this file and the code disagree, the code is right, and this file needs correcting.

## Progress

| Step | Status | Who |
| --- | --- | --- |
| 0. Project setup | Done | Tyrone |
| 1. World base | Built, waiting for Tyrone's yes | Tyrone |
| 2. Player | Built, waiting for Tyrone's yes | Tyrone |
| 2b. Backpack and bike bags | Built, waiting for Tyrone's yes | Tyrone |
| 3. Motorcycle and dash | Built, waiting for Tyrone's yes | Tyrone |
| 4. Loot and first places | Built, waiting for Tyrone's yes | Tyrone |
| 5. Survival, tent and saving | Being built | Tyrone |
| 6. Simple crafting | Next, once Step 5 is in `step-1-world` | Flows |
| 7 to 16 | Not started | Nobody yet. Ask before starting one |

Step 6 waits because crafting needs the saving and the items of Step 5. The handoff notes of Step 5 say which files it uses, and where crafting connects to it.

## What the game is

A motorcycle survival game with no ending, for Windows. You are a nomad crossing a huge map, five years after most people died, while nature takes the world back. You ride, search places, survive, craft, upgrade the bike, build bases, and meet traders and gangs. It is planned for 1 to 4 players in co-op, with one player hosting.

**Look:** painted and chunky, not realistic. Solid, slightly oversized shapes, flat-faced rocks, big simple leaves. Fresh greens and grey concrete, with rust red kept for things that matter. Clear blue days, orange sunsets, and haze that fades distant hills in layers. Ivy on concrete, grass through the road, and always a landmark on the horizon.

**Target:** 60 frames per second at 1080p on an NVIDIA RTX 3060 Laptop with 6 GB of graphics memory.

**Who owns what:** each person takes a side and owns its modules. Who takes which is not decided yet. Until it is, the progress table and the handoff notes say who works where.

| Side | Modules | Owner |
| --- | --- | --- |
| Player side | player, motorcycle, inventory, crafting, building, weapons | Not decided |
| World side | world, climate, places, animals, npcs, outposts | Not decided |
| Shared | core, net, ui, art, and the `game` folder | Both |

## How it is built

Godot 4.8, standard version (not .NET), GDScript, Forward+ renderer, Jolt physics. Large files are in Git LFS, except in `addons`.

| Place | What is there |
| --- | --- |
| `game/main.tscn` | Starts the game: menu, health bar, and the level while a session runs |
| `game/level.gd`, `level.tscn` | The one place that connects modules to each other |
| `modules/<name>/` | One folder per part of the game, with a README, and usually a `test/` scene to run with F6 |
| `tests/` | Automatic checks |
| `handoff/` | A note for every commit, and `read.sh` to print them |
| `docs/` | This briefing, and the guide for [joining](joining.md) |
| `addons/` | Terrain3D 1.1.0, Godot Motion Blur, Easy Compositor |

`animals`, `building`, `crafting`, `npcs`, `outposts` and `weapons` hold only a README so far.

**How modules talk.** They emit signals on `Events` (`modules/core/events.gd`) and others listen. When a module needs something from another, `game/level.gd` passes it in, often as a `Callable`. For example, it sets `Motorcycle.water_height = _world.water_height`. Follow that pattern.

**Available everywhere (autoloads):**
- `Events`: the shared signals. Add one only when something uses it.
- `Items`: every item, loaded from `modules/core/items/data/*.tres`.
- `SaveGame`: saving. A module calls `register_section(name, writer, reader)`.
- `TestMenu`: buttons and sliders in the F1 menu, with `add_button` and `add_slider`.
- `Net`: hosting, joining and leaving, over Godot's ENet on UDP port 24565, for up to 4 players.

**Content is data files:**
- **Item:** duplicate a file in `modules/core/items/data` and give it a new `id`. Ids are unique, lowercase and never change, because saves refer to them.
- **Bag or container size:** a file in `modules/inventory/bags`, named after its `id`.
- **Loot list:** a file in `modules/places/loot`.
- **Motorcycle:** a file in `modules/motorcycle/data`, plus a scene that inherits `motorcycle.tscn`.

**Something to use with E:** add an `Interactable` (in core) with a collision shape, set its `text`, and connect `used`. The signal fires only on the PC of the player who pressed the key.

**Save format:** JSON in `user://saves/`, with a header (`format`, `version`, `game_version`, `saved_at`) and one section per module. Godot types survive, objects are never stored, and only the host saves. Raise `VERSION` in `save_file.gd` and convert old files in `_upgrade` when the layout changes. The system works, but **no module uses it yet**.

**Who decides what in co-op:**

| What | Who decides |
| --- | --- |
| Your own walking and riding | Your PC, then sent to the others |
| Who rides a bike, items, loot, and later crafting and building | The host |
| Later: animals, gangs, traders, bullet hits | The host |
| Time of day, and later weather and season | The host sends it |
| Dust, tracks, leaves, ragdoll limbs, camera | Each PC for itself |

**Code style:** match the existing files. Typed GDScript, tabs, LF line endings, `##` comments that explain in plain words, and settings as constants or exported values with a comment.

## Graphics

Tyrone asked for all of these. Keep to where each one is used, because the look is painted and graphics memory is limited.

| Feature | Where it is used | Where it is not | In the game now |
| --- | --- | --- | --- |
| Ambient occlusion | Soft darkening under bikes, ivy, rocks and roofs | Never strong, so the painted look stays clean | Yes |
| Shadows | Sharp sun shadows near the player, and contact shadows for grass and stones | They fade out before the haze begins | Yes |
| Post-processing | Tone, glow and colour. Later, colours shift by biome and season | Nowhere left out | Yes, without the shifts |
| PBR materials | Everywhere, with painted textures | Nowhere left out, but never with realistic textures | Yes |
| Displacement | Ground textures near the camera, through Terrain3D | Not on other objects, where it is only a depth illusion. Wheels and feet don't feel it | Yes |
| Fog | Volumetric fog for light shafts and dust storms nearby, normal fog for far haze. Wheel dust has its own shader | No volumetric fog in the distance | Yes, except dust storms |
| Cloth simulation | A few close items: banners, tent flaps, a tarp | Everything else sways with a cheap wind shader, because real cloth is costly | No. Plants use the wind shader |
| Subdivision surface | In Blender, before export, for smooth parts such as the tank, tyres and bags | Not live in the game. Rocks and buildings stay flat-faced | No |
| HDRI lighting | The garage, menus and testing materials | Not the open world: one image is one fixed time of day, so the world has a painted sky that changes | No |
| Depth of field | Aiming, the garage and photo moments | Very light while riding, so you can see the road | No |
| Motion blur | Grows with the speed of the bike, through an add-on | Can be turned off | No, only in its test scene |
| Upscaling | FSR 2.2 on any card, and DLSS as an extra on NVIDIA RTX cards | The game never depends on DLSS | FSR 2.2, in the F1 menu |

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

## What is built (Steps 0 to 4)

**World:** 16 x 16 km, with the middle at 0, 0, the sea at height 0, and north at -Z. Seven biomes: green valley (start), pine mountains, desert, canyons, wetland, snow mountains and a ruined city about 2 km west of the start. Rivers, roads, dirt tracks and bridges. Trees, rocks and grass load around the player. Day and night, where a day lasts 48 real minutes. Dust and tyre marks that differ per ground. Outside the start area and the city there are no buildings yet.

**Player:** walk, run, crouch, jump, climb walls of 0.45 to 1.7 m, and swim on the surface (no diving). Health bar, ragdoll falls, and fall damage of at most 35 of 100 that never kills. Each piece of clothing is its own node, ready for gear.

**Motorcycle:** one tall rally bike with its own physics, not Godot's vehicle body. It has 12 types of ground with their own grip, a speed and fuel dashboard, and a 12 litre tank that lasts about 12 minutes at full throttle. On an empty tank you can only push it along at walking speed. Top speed is 30 m/s (108 km/h).

**Inventory:** a 12-slot backpack, two side bags of 8 slots and a rear roll of 6. Move, stack, split, drop and pick up. `change_bag` swaps in another size and keeps the contents.

**Loot:** 22 kinds of item. Five first places near the start: fuel station, water tower, house, farm and a roadside lorry wreck. Wrecked cars, vans and buses can be searched too, also in the city. Containers refill after 3 game days once nobody is within 150 m. Fuel you find can go in the tank.

**Map screen:** the whole map, with your position and direction, and the bike when you are not on it.

The keys are in the [README](../README.md#play-it).

## Decisions and known gaps

### What Tyrone decided
Do not undo these without asking Tyrone.

- **Two-player features wait until Step 16**, but everything is built with a second player in mind. Use the table under [How it is built](#how-it-is-built), so co-op can be added without a rebuild.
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
- `tests/run_all.sh` has not been run since commit `b63107d` (31 December). Steps 2 to 4 and part of Step 1 came after it. Two test files were changed without being run. Expect that the first run may need fixes, and run it before your first change so you know which failures are old. On Windows, use Git Bash with `GODOT` set to the Godot program.
- `tests/map_check.tscn` needs a graphics card and a window. Run it after map changes.
- Playing from two different PCs has never been tested.
- The frame rate has not been measured since Steps 3 and 4. Watch the city, and look for grass coming through floors.
- An earlier version threw the rider off when standing on dirt. The cause was never found.

### What is missing
- Nothing is saved. Items are lost when the host stops.
- Food, drinks, heals and tools can be carried but not used. Only fuel does something.
- Items have no pictures, and there is no sound.
- You cannot die.
- Motion blur works in its test scene, but is not in the game.

### Open co-op items, for Step 16
- Smooth movement of other players over a slow connection.
- Errors when three players join over a slow connection. One run logged "Node not found" about a `MultiplayerSynchronizer`. Likely the order in which players are set up, not confirmed.
- Two windows started at the same moment sometimes both try to host. Likely the port check in `Net.quick_play()`, not confirmed.
- Two players riding side by side, sharing bike bags without losing or doubling items (built, not played), and raiding together.
- Friendly fire off by default, with a host setting.
- Every finished step played with two connected players.

## The plan

Steps are built in this order, and normally one at a time. Numbers are starting values to tune while playing. Tyrone also keeps this plan as a [page with tick boxes](https://claude.ai/artifact/RbYot5T3HGR5FqYmkvhF81), which not everyone can open. This file is the one to follow.

A step is **Done** when all of these are true:
- It plays with F5 in the full game, and with F6 in its own test scene.
- It is built with a second player in mind, and any co-op work left out is listed.
- It saves and loads (from Step 5 on, with earlier steps added then).
- There are no errors, warnings, leftover test code or unused files.
- It holds the target frame rate in the heaviest spot.
- Tyrone has played it and said yes. The version is then tagged.

### Step 5: Survival, tent and saving
- Food and water meters, with slow damage when empty
- Starting kit: small tent, 3 cans of food, a water bottle, half a tank of fuel
- A tent you pitch, sleep in and pack onto the bike
- Drinking from rivers, with boiling to make it safe
- Dying: you drop your backpack and wake at your last tent or bed
- Saving and loading the world, the bike and each player. The host owns the save, including friends' characters
- **Test:** let the meters run down, eat, sleep, save, close, load. Then die once and find your backpack

### Step 6: Simple crafting
- Resources to gather: wood, stone, scrap metal, cloth, herbs, rubber
- A plain recipe list: pick an item, see what it needs, press craft
- Campfire for cooking, workbench for tools and parts
- First 15 recipes across food, heals, tools and shelter pieces
- **Test:** start with nothing, light a campfire, cook a meal, craft a bandage and a tool

### Step 7: Bike upgrades, more bikes and rider gear
- Parts that swap: engine, tyres, suspension, tank, lights
- Bigger backpacks and cargo bags, found or crafted
- Wear and repair
- Paint colours, stickers and handlebar choices
- Two more bikes: a light, quick dirt bike, and a heavy, slow tourer that carries the most
- Helmet, jacket, gloves, trousers and boots, visible on the rider, each reducing fall damage
- **Test:** ride the same hill before and after an engine upgrade, repaint, try all three bikes, and compare a crash with and without gear

### Step 8: Base building
- Snap-together floors, walls, doors and roofs
- Three sizes: lean-to, wooden shed, wooden house
- Storage boxes, bed, workbench and a bike garage
- Bases that stay in the world and can be damaged
- **Test:** build a shed, store items and the bike, save, load, and check it is all there

### Step 9: Guns
- Handgun, added to the starting kit with 6 bullets
- Double-barrel shotgun, hunting rifle and AR to find
- Aiming, recoil, reloading, and hits decided by the host
- Bullets as loot first, then as a workbench recipe
- Recipes to build guns from parts and repair them
- First-person aiming checked at the map's far corners, where shaking is easiest to see
- **Test:** shoot targets at three distances with all four guns, run out, craft more

### Step 10: Animals, hunting and fishing
- Two or three animals per biome, some that flee and some that attack
- Hunting, skinning, raw and cooked meat, hides
- A snare for small animals and a large trap, checked later
- Fishing rod, bait, and different fish for rivers, lakes and coast
- **Test:** hunt a deer, catch something in a snare, land a fish, cook all three

### Step 11: Seasons and weather
- Leaves, grass and snow that change with the season. A season lasts 7 game days
- Rain, fog, dust storms and snow
- Cold and heat that affect food, water and health
- Rivers that rise in spring, and freeze in the mountains in winter
- Riding, animals and forage that change with the season
- **Test:** see all four seasons in one spot, then ride through snow and a dust storm

### Step 12: Farming
- Garden plots that need a shed or house
- Potatoes, corn, beans and tomatoes, each with its own season
- Watering, growing and harvesting, also while you are away
- **Test:** plant potatoes, skip some days, harvest and eat them

### Step 13: Traders and gangs
- Survivors who walk, take cover, shoot and run away
- Traders who swap goods, without money at first
- Gangs that block roads, demand your things or attack
- A simple memory of how each group feels about you
- **Test:** trade, then meet a roadblock and try both paying and fighting

### Step 14: Outposts, towns and raids
- Small gang camps, bigger outposts, and two or three friendly towns
- Guards, alarms and locked loot worth the risk
- Places that refill with people and loot
- Gangs that can raid your base, with a setting to turn it off
- **Test:** raid an outpost, set off the alarm, and carry the loot home

### Step 15: World fill and art pass
- Landmarks seen from far away: Ferris wheel, broken highway, tower, dam
- Places spread so that a ride never feels empty
- Final models, painted textures, ivy, banners and sound
- Final light, shadows, ambient occlusion, colour, haze, depth of field and motion blur
- Low, medium and high settings, with upscaling off, FSR, or DLSS on NVIDIA RTX cards. DLSS needs an add-on, and the game must never depend on it
- **Test:** ride coast to mountains without the test menu. There is always something worth riding to

### Step 16: Co-op release and polish
- Every open co-op item closed (see [the list](#open-co-op-items-for-step-16))
- Invite and join through Steam, most likely with GodotSteam, without router setup
- Joining a game in progress, reconnecting, and the host leaving
- Long sessions with four players spread across the map
- Balance, menus, controller support, a short tutorial, and the Windows release build
- **Test:** install on two PCs, invite through Steam, play an hour, disconnect and rejoin

### Animals and places planned per biome

| Biome | Animals | Typical places |
| --- | --- | --- |
| Green valley | Deer, rabbits, trout | Fuel stations, farms, broken highway |
| Pine mountains | Wolves, goats, bears | Cabins, radio mast, dam |
| Desert | Coyotes, snakes, hares | Motels, airfield, stranded trucks |
| Canyons | Goats, vultures | Mines, bridges, gang camps |
| Wetland | Boar, ducks, catfish | Fishing huts, sunken village |
| Snow mountains | Elk, wolves | Ski resort, weather station |
| City | Stray dogs, pigeons, deer | Towers, Ferris wheel, best loot |
