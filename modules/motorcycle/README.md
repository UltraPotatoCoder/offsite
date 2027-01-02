# motorcycle

Riding, parts, paint and the dashboard.

Part of: Player side.

Test scene: `test/bike_test.tscn` (F6), with hills, bumps, a ramp, a kerb, a wall and a pond. The basic bike is here. That ground all rides like dirt. The other grounds are in the game itself, and F1 takes you there.

## Controls

| Key | On the bike |
| --- | --- |
| E | Get on, and get off when slow |
| F | Open its bags |
| W | Throttle |
| S | Both brakes. Keep holding after stopping to roll back |
| A, D | Steer |
| W, S, A, D in the air | Lift the nose a little, drop it, and turn to the side |
| Space | Rear brake. The longer you hold it while steering, the further the back slides out |
| C | Stand up on the pegs, or sit down. Standing gives more grip, less slip, no wobble, and takes harder landings |
| Mouse | Look around |
| V | Three camera distances, then first person |

## Put a bike in a level

1. Add `motorcycle.tscn` to the level scene, the same on every PC. It faces -Z, and drops onto the ground below by itself. It waits if the ground has not loaded yet.
2. Ground has to be on physics layer 1 ("ground"). Bikes are on layer 3 ("vehicles").
3. The player node moves along with the bike and with the ragdoll, so anything that follows the player keeps working.
4. To move someone who is riding, move their bike:

```gdscript
for bike: Motorcycle in get_tree().get_nodes_in_group(Motorcycle.GROUP):
	if bike.is_ridden_by_me():
		bike.place_at(Transform3D(basis, position))
```

5. For water, set `Motorcycle.water_height` to a function that takes a position and returns the height of the surface there, as `game/level.gd` does. Water up to `wading_depth` slows the bike. Deeper water stops it, and a bike that ends up in it goes back to the last dry spot.
6. For the ground, set `Motorcycle.ground_kind` to a function that takes a position and returns the number of the terrain texture there. `ground_grip.gd` says how each one rides. Without it everything rides like dirt, and the back wheel never wobbles.
7. To put luggage on it, call `attach(node)` on every PC, as `game/level.gd` does with the bags.

The F1 test menu has "Bring a bike to me", "Fill the tank" and "Leave 2% in the tank".

## Fuel

A bike starts with a full tank, but `game/level.gd` leaves half of it in a new world. To add fuel, for example from a pump or a can, call this on one PC, whoever is riding:

```gdscript
var used := bike.add_fuel(5.0)  # litres
```

It returns how many litres went in, which is less when the tank gets full. A negative number takes fuel out. `bike.fuel` is how much there is now, and `bike.data.tank_size` is a full tank. Both are the same on every PC.

On an empty tank the bike rolls on, and W only pushes it along at walking speed.

## How it works

- `motorcycle.gd` has its own physics: three rays per wheel, a spring that stiffens as it is pressed in, a nose that dives under braking, and grip limited by the slope. How hard it corners and how far it leans are separate numbers. The back slips out a little in corners, more on the throttle or the brakes, and much further with Space. It builds up over `slip_build` seconds and fades over `slip_fade`. That swings the bike around its front wheel. All riding goes through `drive(throttle, steer, skid, delta)`.
- `ground_grip.gd` lists the grounds: how well the tyres pull and hold in a corner, how much the ground slows the wheels, and how far the back slips out. Shallow water makes any ground more slippery. To change a ground, change its line there.
- How hard something is hit decides what happens. Under about half of `crash_speed` the bike only loses speed. From there on it is shaken, with less grip for a moment and the bars turned away. At `crash_speed` the rider is thrown off, further and with more damage the harder it was. Landings do the same with `landing_speed`.
- `dash/bike_dash.tscn` is the dial on the rider's screen, and `dash/bike_screen.tscn` the small screen on the bike, which everybody sees. Both come with `motorcycle.tscn`.
- The rider's PC uses up the fuel and sends it along with the position. A parked bike's fuel belongs to the host. `add_fuel` sends it to the right one.
- Above `wobble_from` the back wheel and the tail wobble a little on sand and snow, with the rider sitting. Only those parts of the model move, not the bike itself or the rider.
- The rider's PC moves the bike, and the host decides who rides it. A parked bike does not move.
- A rider who dies lets go, and the bike falls over.
- The host saves where each bike is and how much fuel it has, under the name of its node. Keep those names.
- Other modules hear about it through `Events.ride_started`, `ride_ended` and `rider_thrown`. `Events.wheel_rolled` tells where each wheel touches the ground, which the world module turns into dust and tyre marks.
- `data/*.tres` holds the numbers for a bike: speed, brakes, tank and fuel use, grip, suspension, where the rider sits, and how hard a crash has to be. To add a bike, add a data file and a scene that inherits `motorcycle.tscn` with another model.
- The model is built by `models/build_rally_bike.py`. Every part is its own node, so Step 7 can swap parts and repaint `PaintMain` and `PaintSecond`. The script needs the nodes `Steering`, `ForkLower`, `FrontWheel`, `Swingarm`, `RearWheel`, `Tail`, `Kickstand` and `Dashboard`. The origin of `Dashboard` is the middle of its glass.
