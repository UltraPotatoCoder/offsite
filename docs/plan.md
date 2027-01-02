# OffSite: the plan

What gets built, in which order, by whom, and how each step is tested. **This is the version both Claudes follow.**

- What is built so far, what Tyrone decided and what is not proven is in the [briefing](briefing.md). The rules for working together are in [CLAUDE.md](../CLAUDE.md). They are not repeated here.
- Tyrone also keeps this plan as a [page with tick boxes](https://claude.ai/artifact/RbYot5T3HGR5FqYmkvhF81), which not everyone can open. Both say the same. If they ever differ, follow this file. Mention any change to this file in your handoff note, so that the page can follow.

**In this file:** [Progress](#progress) · [When a step is Done](#when-a-step-is-done) · [Steps](#steps) · [Open co-op items](#open-co-op-items) · [Online](#online) · [Map](#map) · [Art style](#art-style) · [Graphics](#graphics) · [Risks](#risks)

## Progress

| Step | When it is done, you can | Status | Builder |
| --- | --- | --- | --- |
| 0. Project setup | Press F5 and have two players join each other in an empty test room | Done | Tyrone |
| 1. World base | Ride a basic bike around the whole 16 x 16 km map, with every biome roughed in | Cleaning up | Tyrone |
| 2. Player | Walk, run, jump, climb and swim around that world | Cleaning up | Tyrone |
| 2b. Backpack and bike bags | Carry items in a basic backpack and in the bike's bags | Cleaning up | Tyrone |
| 3. Motorcycle and dash | Ride across the map with luggage on the bike, watching speed and fuel | Cleaning up | Tyrone |
| 4. Loot and first places | Search a fuel station and carry things home | Cleaning up | Tyrone |
| 5. Survival, tent and saving | Eat, drink, sleep, die, and continue tomorrow | Cleaning up | Tyrone |
| 6. Simple crafting | Turn scrap into food, heals and tools | Not started | Flows |
| 7. Bike upgrades, more bikes and rider gear | Repair, paint and upgrade three different motorcycles, and dress your rider in protective gear | Not started |  |
| 8. Base building | Build anything from a shed to a wooden house | Not started |  |
| 9. Guns | Fight and hunt with a handgun, a double barrel, a hunting rifle and an AR | Not started |  |
| 10. Animals, hunting and fishing | Hunt, trap and fish in every biome | Building | Flows |
| 11. Seasons and weather | Live through spring, summer, autumn and winter | Not started |  |
| 12. Farming | Grow food at a shed or house | Not started |  |
| 13. Traders and gangs | Trade with some survivors and get robbed by others | Not started |  |
| 14. Outposts, towns and raids | Raid a gang outpost and take its loot | Not started |  |
| 15. World fill and art pass | Find places worth stopping for everywhere, in the final look | Not started |  |
| 16. Co-op release and polish | Play online with friends without any network setup | Not started |  |
| 17. Online servers | Play on a server that is always on, with about 30 players, and find your things there next time | Not started |  |

- **Status** goes from Not started to Building, then Cleaning up (built, and waiting for Tyrone's yes), then Done.
- **Order:** normally one step is open at a time, and the next one waits for Done. Tyrone chose to go ahead without waiting for Steps 1 to 4. Step 6 waits until Step 5 is in `step-1-world`, because crafting needs its saving and its items. Meanwhile Flows has started on the animals of Step 10.
- **No builder** means nobody has it yet. Ask the person you work for before starting one.
- **Steps 1 to 4 become Done** with Tyrone's yes to each, and one full run of `tests/run_all.sh` with nothing failing. The briefing says [what is not proven](briefing.md#what-is-not-proven).

## When a step is Done

All six must be true:

1. It plays straight away with F5 in the full game, and with F6 in its own small test scene.
2. It is built with a second player in mind, and any co-op work it leaves out is listed under [Open co-op items](#open-co-op-items).
3. It saves and loads correctly (from Step 5 on, with earlier steps added then).
4. There are no errors or warnings, and test code and unused files are gone.
5. The game still holds the target frame rate in the heaviest spot so far.
6. Tyrone has played it and said yes. The version is then tagged in GitHub.

Each step adds its own buttons to the F1 test menu, such as jumping ahead in time or getting items, so it can be tried on the spot. The release version leaves the test menu out and starts on a normal main menu.

## Steps

A box is ticked once Tyrone has played it and said yes. That is why the boxes of Steps 1 to 5 are still open, although those steps are built. Numbers such as slot counts are starting values to tune while playing.

Tyrone can still change these three: dying makes you drop your backpack and wake at your last tent or bed (Step 5, built that way), a season lasts 7 game days of 48 real minutes each (Step 11), and friendly fire is off, with a host setting to turn it on (Step 16).

### Step 0: Project setup

- [x] Godot 4.8 project in the GitHub repo, with Git LFS (GitHub's storage for large files) for models and textures
- [x] One folder per module, as listed in the [README](../README.md#modules)
- [x] Core pieces: shared event list, item list, save file format
- [x] Host and join screen, with two players moving as capsules in a test room
- [x] Terrain, motion blur and Steam add-ons each tried in Godot 4.8 and either kept or dropped
- [x] F5 in Godot goes straight into the game, with no menu first

**Test it:** press F5 and walk around the test room at once. Then set Godot to run two copies and press F5 again. Each window should show both capsules moving.

### Step 1: World base

- [ ] 16 x 16 km terrain with hills, canyons, rivers and coast, generated by a script so it can be rebuilt
- [ ] All seven biomes painted roughly, each with its own ground, trees and rocks
- [ ] Main roads, dirt tracks, bridges and river crossings
- [ ] World loading in pieces around each player
- [ ] Day and night, sky, sun and distance haze
- [ ] One 1 x 1 km "home valley" finished to the reference picture's look, as the quality bar for everything after
- [ ] Shaking and frame rate checked at the map's far corners
- [ ] The test menu, with jumps to every biome and a time-of-day slider
- [ ] One exported Windows build that starts and runs, carried over from Step 0
- [ ] Sun shadows that are sharp near the player and fade with distance, with contact shadows for grass and stones
- [ ] Ambient occlusion and basic post-processing: tone, glow and colour
- [ ] FSR 2.2 upscaling as a switch in the test menu, checked for smearing on grass and terrain
- [ ] A basic bike you can ride from the start point: get on and off, go, brake, steer
- [ ] A basic rider in simple clothes, with each piece of clothing separate so it can be swapped later
- [ ] One camera key that steps through three third-person distances, then first person
- [ ] Ragdoll falls: the rider goes limp in a crash, takes slight damage, then gets up
- [ ] Steering, suspension and brakes that feel good, with shallow water you can cross and deep water that stops the bike
- [ ] Grass that stays in place while you ride, and plants visible from much further away
- [ ] Real depth on every ground texture near the camera, not only flat pictures
- [ ] Volumetric dust behind the wheels, different for each terrain
- [ ] Tire marks left on the ground where the bike has been
- [ ] Standing up on the bike with the C key

**Test it:** press F5, get on the bike and ride out of the home valley. Step through all four camera views, stand up with C, cross shallow water, and crash once to see the rider fall and get up. Look back for dust and tire marks on each kind of ground. Then use the test menu to jump to each biome and all four corners, and ride there too. Nothing should shake, vanish or freeze.

**First bike's look:** a tall rally adventure bike, from the photo Tyrone shared. It has a high windscreen and front fender, a big white tank with red panels, red front forks, a black seat, a red frame at the back, and large spoked wheels. It is built in the game's chunky, flat-faced style, without real brand names or logos.

### Step 2: Player

- [ ] Walk, run, crouch, jump, climb low walls, swim
- [ ] All four camera views working on foot, with third person not clipping through walls
- [ ] One "interact" key used by everything later (doors, loot, bike, traders)
- [ ] Health bar, slight damage and ragdoll when falling on foot, and basic animations

**Test it:** walk through the home valley, climb a wall, swim across the river and fall off a cliff.

### Step 2b: Backpack and bike bags

- [ ] Basic player inventory: a small backpack with 12 slots, opened with Tab
- [ ] Basic bike inventory: side bags (8 slots each) and a rear roll (6 slots), visible on the bike, that stay with it. F opens them right beside the bike or while riding
- [ ] Move items between the backpack and the bike's bags, stack them, drop them and pick them up
- [ ] Each bag carries its own size, so bigger backpacks and better cargo bags can be added later without rebuilding the inventory. Swapping in a larger test bag keeps every item
- [ ] Test menu buttons that give you items, until loot arrives in Step 4

**Test it:** fill your backpack from the test menu, move things into the side bags, ride away and check they are still there. Then swap in a larger backpack and larger side bags, and check that nothing is missing.

### Step 3: Motorcycle and dash

- [ ] The basic bike from Step 1 finished in full detail, keeping its look
- [ ] Better riding on top of Step 1: lean, jumps, and crashes that depend on speed
- [ ] Different grip on road, dirt, sand, rock, mud, snow and shallow water
- [ ] Dashboard with speed and fuel, and fuel that runs out

**Test it:** ride on road, sand, mud and snow and feel the difference, cross a river, then keep going until the fuel runs out.

**First full ride:** the map is playable on a basic bike from Step 1. After Step 3 the ride is complete, with luggage, fuel and different grip on each ground.

### Step 4: Loot and first places

- [ ] Lootable boxes, cars, shelves and fuel pumps
- [ ] Loot lists per type of place, refilling after some game days when nobody is near
- [ ] First five places: fuel station, house, farm, roadside wreck, water tower
- [ ] In-game map on M, showing where you are, which way you face and where you left the bike

**Test it:** search the fuel station until your backpack is full, load the rest into the bike's bags and carry it all home. Press M on the way and check that the map shows you in the right place.

### Step 5: Survival, tent and saving

- [ ] Food and water meters, with slow damage when empty
- [ ] Starting kit: small tent, 3 cans of food, a water bottle, half a tank of fuel
- [ ] Tent you pitch, sleep in and pack onto the bike
- [ ] Drinking from rivers, with boiling to make it safe
- [ ] Dying, dropping your backpack and waking up
- [ ] Saving and loading the world, the bike and each player

**Test it:** let food and water run down, eat, sleep in the tent, save, close the game and load it again. Then die once and find your backpack.

### Step 6: Simple crafting

**Builder:** Flows, on their own PC, once Step 5 is in the game.

- [ ] Resources to gather: wood, stone, scrap metal, cloth, herbs, rubber
- [ ] A plain recipe list: pick an item, see what it needs, press craft
- [ ] Campfire for cooking and boiling water, in place of the "Boil the water" button from Step 5, and a workbench for tools and parts
- [ ] First 15 recipes across food, heals, tools and shelter pieces

**Test it:** start with nothing, gather resources, light a campfire, cook a meal and craft a bandage and a tool.

### Step 7: Bike upgrades, more bikes and rider gear

- [ ] Parts that swap: engine, tyres, suspension, tank, lights
- [ ] Bigger backpacks for the rider and better cargo bags for the bike, found or crafted, built on the Step 2b inventory
- [ ] Wear and repair, so parts matter
- [ ] Paint colours, stickers and handlebar choices
- [ ] Two more bikes: a light, quick dirt bike and a heavy, slow tourer that carries the most
- [ ] Clothes and gear for the rider: helmet, jacket, gloves, trousers and boots, found or crafted, and visible on the rider
- [ ] Fall damage that gets smaller with each piece of gear worn

**Test it:** ride the same hill before and after an engine upgrade, repaint the bike, then try all three motorcycles. Fit a bigger backpack and better cargo bags, and check that you can carry more. Crash at the same speed with and without full gear and compare the damage.

### Step 8: Base building

- [ ] Snap-together floors, walls, doors and roofs
- [ ] Three sizes of shelter: lean-to, wooden shed, wooden house
- [ ] Storage boxes, bed, workbench and a bike garage
- [ ] Bases that stay in the world and can be damaged

**Test it:** build a shed, store items and park the bike inside, then save, load and check that all of it is still there.

### Step 9: Guns

- [ ] Handgun, added to the starting kit with 6 bullets
- [ ] Double-barrel shotgun, hunting rifle and AR to find
- [ ] Aiming, recoil, reloading and hits decided by the host
- [ ] Bullets as loot first, then as a workbench recipe
- [ ] Recipes for building guns from parts and repairing them
- [ ] Aiming in first person checked at the map's far corners, because zooming in makes any shaking easier to see

**Test it:** shoot targets at three distances with all four guns, run out of bullets, then craft more.

### Step 10: Animals, hunting and fishing

**Builder:** Flows. Deer, rabbits and wolves are built on a branch of their own, and get connected to the game once Step 5 is in. Hunting, traps and fishing are not part of that yet.

- [ ] Two or three animals per biome, some that flee and some that attack
- [ ] Hunting, skinning, raw and cooked meat, hides
- [ ] Snare for small animals, large trap, and checking them later
- [ ] Fishing rod, bait, and different fish for rivers, lakes and coast

**Test it:** hunt a deer with the rifle, catch something in a snare, land a fish, and cook all three.

### Step 11: Seasons and weather

- [ ] Leaves, grass and snow that change colour and cover with the season
- [ ] Rain, fog, dust storms and snow
- [ ] Cold and heat that affect food, water and health
- [ ] Rivers that rise in spring and freeze in the mountains in winter
- [ ] Riding, animals and forage that change with the season

**Test it:** use the test menu to go through all four seasons in the same spot, then ride through snow and a dust storm.

### Step 12: Farming

- [ ] Garden plots that need a shed or house
- [ ] Potatoes, corn, beans and tomatoes, each with its own season
- [ ] Watering, growing and harvesting, including while you are away

**Test it:** plant potatoes, skip ahead a few days with the test menu, harvest and eat them.

### Step 13: Traders and gangs

- [ ] Survivors who walk, take cover, shoot and run away
- [ ] Traders who swap goods, with no money at first
- [ ] Gangs that block roads, demand your things or attack
- [ ] A simple memory of how each group feels about you

**Test it:** swap goods with a trader, then ride into a gang roadblock and try both paying and fighting.

### Step 14: Outposts, towns and raids

- [ ] Small gang camps, bigger outposts and two or three friendly towns
- [ ] Guards, alarms and locked loot worth the risk
- [ ] Places that refill with people and loot over time
- [ ] Gangs that can raid your base, with a setting to turn it off

**Test it:** raid an outpost, set off the alarm, and carry the loot home.

### Step 15: World fill and art pass

- [ ] Landmarks you can see from far away: ferris wheel, broken highway, tower, dam
- [ ] Places spread over the map so a ride never feels empty
- [ ] Final models, painted textures, ivy, banners and sound
- [ ] Final light, shadows, ambient occlusion, colour, haze, depth of field and motion blur settings
- [ ] Low, medium and high graphics settings, with upscaling set to off, FSR, or DLSS on NVIDIA RTX cards

**Test it:** ride coast to mountains without the test menu. You should always see something worth riding to.

### Step 16: Co-op release and polish

- [ ] Every [open co-op item](#open-co-op-items) closed
- [ ] Invite and join through Steam, with no router setup
- [ ] Joining a game in progress, reconnecting, and the host leaving
- [ ] Long test sessions with four players spread across the map
- [ ] Balance, menus, controller support and a short tutorial
- [ ] Windows release build

**Test it:** install the Windows build on both PCs, invite your friend through Steam, play for an hour, disconnect and rejoin.

### Step 17: Online servers

This step needs Steam accounts from Step 16 and saving from Step 5. It also needs the [open co-op items](#open-co-op-items) closed first, above all smooth movement over a slow connection, joining without errors, and shared bike bags that never lose or double items.

- [ ] A server version that runs by itself, with nobody hosting or playing on it
- [ ] About 30 players on one server, spread over the whole map. The limit is 4 until then
- [ ] Each player's items, bike and position saved on the server under their Steam account, and there when they come back
- [ ] A new world every month, with a choice of what players keep, such as clothes or bike paint
- [ ] Protection against cheating: the server checks movement, hits and items instead of trusting each PC
- [ ] Automatic backups, with one of them restored as a test
- [ ] A load test with about 30 players, real or simulated, that decides the server size
- [ ] One rented cloud server for a test month, chosen from [Server options and costs](#server-options-and-costs)

**Test it:** join the server from two PCs, collect items, park the bike and leave. Restart the server, join again and check that your items, bike and position are as you left them. Then start a new month and check that you keep only what was chosen.

## Open co-op items

Two-player features wait here until Step 16, which closes them all. Until then every step is built with a second player in mind, so that co-op can be added without rebuilding it. **Anything a step leaves out for co-op is added to this list.**

- [ ] Smooth movement of the other player over a slow connection
- [ ] No errors when three players join over a slow connection. One test run logged two "Node not found" lines about another player's `MultiplayerSynchronizer`, and still finished. The likely cause is the order in which players are set up when joining, which is not confirmed yet
- [ ] Two game windows started at the same moment always end up in one game. The `coop_check` test failed once with "Couldn't create an ENet host", then passed twice, and failed once more with two other game windows open. The likely cause is that `Net.quick_play()` checks for a free port before hosting, so both copies can try to host. That is not confirmed yet
- [ ] Two players riding side by side
- [ ] Two players can use the same bike bags without losing or doubling items
- [ ] Two players raiding an outpost together
- [ ] Friendly fire off, with a host setting to turn it on
- [ ] A friend's character, backpack and place saved in the host's world, and the starting kit for a friend who is new. Only the host's are saved now, and only the host gets the kit. The save already has a file for each player
- [ ] Sleeping together. One player who sleeps moves the clock on for everybody now
- [ ] Two game windows on one PC count as the same player in a save, because they share one id. Steam accounts would solve it
- [ ] Every finished step played with two connected players, who see the same thing

## Online

Up to 4 players, one of them hosting, until Step 17. Who decides what between the host and the other PCs is in the briefing, under [How it is built](briefing.md#how-it-is-built).

### What the big map changes

- **The host works harder when players split up.** It must keep the area around every player active, so four players in four corners can cost up to four times as much. This is why the group stops at four, and it is the hardest part of the 30-player servers in Step 17.
- **Players only receive what is near them.** Godot can [hide objects from chosen players](https://docs.godotengine.org/en/latest/classes/class_multiplayersynchronizer.html), so distant animals and loot are not sent.
- **Solid ground follows only one player.** Each PC handles its own bike, and the host's animals and gangs read the ground height directly.
- **The host owns the save.** A friend's character is stored in the host's world.

### Connecting

Until Step 16, players connect with Godot's built-in networking. It works on the same home network, but over the internet the host must open a UDP port on the router. Step 16 moves to Steam invites, most likely through [GodotSteam](https://codeberg.org/godotsteam/godotsteam). It loads in Godot 4.8, but real invites are untested.

### Server options and costs

This is for Step 17. One server that is always on, with about 30 players, should cost roughly €50 to €130 a month. **Start with one rented cloud server for a test month.** The load test then decides the size. Prices were found on January 2, 2027, without VAT, and must be checked again before renting.

| Option | Cost per month | Good for |
| --- | --- | --- |
| Your own PC | Only electricity | Testing with friends |
| Rented cloud server, such as [Hetzner](https://costgoat.com/pricing/hetzner) | About €52 (2 cores) or €103 (4 cores), with backups | The first public server |
| Whole gaming machine, such as [OVH](https://www.ovhcloud.com/en-ie/bare-metal/game/game-64/) | €280, plus €280 for setup | Several servers, with protection against attacks |
| Servers that start and stop by themselves, such as [Amazon GameLift](https://aws.amazon.com/gamelift/servers/pricing/) | From about $72 if always on | Many short matches, so not a great fit |
| Players rent their own | Nothing for us | Later, if the game gets popular |

For comparison, a 50-player [Rust server](https://www.g-portal.com/gb/gameserver/rust-server-hosting) rents for about $39 a month. Putting the game on Steam costs [$100 once](https://partner.steamgames.com/doc/gettingstarted/appfee), paid back after the game has earned $1,000.

## Map

One fixed map of 16 x 16 km, with loot that refills so you can roam forever. That is the largest size the normal Godot download handles well in third person, because positions get less exact further from the middle. In first person, close things such as hands and handlebars may shimmer slightly more than 4 km out. The sea and steep mountains close off the edges, so there are no invisible walls. The larger risk is emptiness: every kilometre needs places worth finding.

### Biomes

| Biome | Ground and riding | Animals | Typical places |
| --- | --- | --- | --- |
| Green river valley (start) | Grass and dirt, easy | Deer, rabbits, trout | Fuel stations, farms, broken highway |
| Pine mountains | Rock and roots, steep | Wolves, goats, bears | Cabins, radio mast, dam |
| Sandy desert | Deep sand, slow and thirsty | Coyotes, snakes, hares | Motels, airfield, stranded trucks |
| Rocky canyons | Loose stone, jumps | Goats, vultures | Mines, bridges, gang camps |
| Wetlands and delta | Mud and river crossings | Boar, ducks, catfish | Fishing huts, sunken village |
| Snowy highlands | Snow and ice, cold | Elk, wolves | Ski resort, weather station |
| Overgrown city | Cracked roads, rubble | Stray dogs, pigeons, deer | Towers, ferris wheel, best loot |

### What loads around a player

| Distance from a player | What exists there |
| --- | --- |
| 0 to 250 m | Everything: loot, animals, people, collisions, grass |
| 250 m to 1 km | Buildings and trees in simpler versions, no loot or animals |
| 1 to 4 km | Tree and building stand-ins, landmarks |
| Beyond 4 km | Terrain shape, haze and the biggest landmarks |

### What was measured in Step 1

On the target laptop (RTX 3060 Laptop, 6 GB) on December 31, 2026, before Steps 3 and 4 were built:

- **Slowest place:** 91 frames per second, in the pine forest, with ground depth, dust and tyre tracks.
- **Dust and tracks:** 93 to 101 frames per second with four simulated bikes in front of the camera, against 118 to 132 without, at 1920 x 1080. At most 384 dust puffs and 6,144 pieces of track exist at once, shared by all players.
- **Shaking in first person:** at most 1.9 pixels, near the corners.
- **FSR 2.2:** about 20 to 30% faster. Still pictures show no smearing. It has not been judged in motion.

## Art style

Painted and chunky, not realistic.

- **Shapes:** solid, slightly oversized forms, flat-faced rocks, big simple leaves.
- **Colour:** fresh greens and grey concrete, with rust red kept for things that matter, such as your bike, fuel stations and gang banners.
- **Light:** clear blue days and orange sunsets, with haze that fades distant hills in layers.
- **Story:** ivy on every concrete edge, grass through the road, rusted cars and buses, deer where people used to be. It is lusher than five years would really make it.
- **Horizon:** always one landmark in view to ride towards.

## Graphics

Tyrone asked for all of these. Keep to where each one is used, because the look is painted and 6 GB of graphics memory has to hold textures, shadows and terrain together. "In the game now" was read from the scenes and settings, not checked by playing. Update it when you add one.

| Feature | Where it is used | Limits | In the game now |
| --- | --- | --- | --- |
| Ambient occlusion | Soft darkening under bikes, ivy, rocks and roofs | Never strong, so the painted look stays clean | Yes |
| Shadows | Sharp sun shadows near the player, and contact shadows for grass and stones | They fade out before the haze begins | Yes |
| Post-processing | Tone, glow and colour. Later, colours shift by biome and season | None | Yes, without the shifts |
| PBR materials | Everywhere, with painted textures | Never with realistic textures | Yes |
| Displacement | Every ground texture near the camera, from ruts and stones to cracked roads, through Terrain3D | On other objects it is only a depth illusion. Wheels and feet don't feel it | Yes |
| Volumetric fog | Light shafts and dust storms nearby, with normal fog for far haze | Not in the distance | Yes, except dust storms |
| Volumetric dust | Behind the wheels, different for each ground, drawn by its own shader | Each PC draws its own, and never sends it | Yes |
| Cloth simulation | A few close items: banners, tent flaps, a tarp | Real cloth is costly, so everything else sways with a cheap wind shader | No. Plants use the wind shader |
| Subdivision surface | In Blender, before export, for smooth parts such as the tank, tyres and bags | Not live in the game. Rocks and buildings stay flat-faced | No |
| HDRI lighting | The garage, menus and testing materials | Not the open world: one image is one fixed time of day, so the world has a painted sky that changes | No |
| Depth of field | Aiming, the garage and photo moments | Very light while riding, so you can see the road | No |
| Motion blur | Grows with the speed of the bike, through the Godot Motion Blur add-on | Can be turned off | No, only in its test scene |
| Upscaling | FSR 2.2 on any card, and DLSS as an extra on NVIDIA RTX cards in Step 15 | The game never depends on DLSS | FSR 2.2, in the F1 menu |

DLSS would come from [Godot ML Upscaler](https://github.com/MILES-FAN/godot-ml-upscaler), a free add-on that is new and little used. NVIDIA's own file must be downloaded separately, under NVIDIA's licence.

Each step's frame rate check also records how much graphics memory is used.

## Risks

| Risk | How we notice | What we do |
| --- | --- | --- |
| The game is very large for one person | A step stays open for weeks | Cut that step to its first two or three boxes and move the rest to Step 15 |
| The big map runs slowly or shakes at the edges | Step 1 tests fail | Shrink to 8 x 8 km before any places are built |
| The bike does not feel good | Step 3 is not fun without any other feature | Stay on Step 3. Godot's own vehicle body is made for cars and [has known issues](https://docs.godotengine.org/en/latest/classes/class_vehiclebody3d.html), so the bike gets its own physics |
| Too many models to make | Steps wait for art | Use simple stand-in shapes, then free or bought models restyled to match |
| An add-on stops being updated | It breaks on a new Godot version | Stay on Godot 4.8 until the add-on works, and upgrade only between steps |
