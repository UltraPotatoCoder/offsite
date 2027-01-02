# motorcycle

Riding, parts, paint and the dashboard.

Part of: Player side.

Test scene: `test/bike_test.tscn` (F6), with hills, bumps, a ramp, a kerb, a wall and a pond. The basic bike is here. Step 3 adds fuel, the dashboard and different grip per ground.

## Controls

| Key | On the bike |
| --- | --- |
| E | Get on, and get off when slow |
| F | Open its bags |
| W | Throttle |
| S | Both brakes. Keep holding after stopping to roll back |
| A, D | Steer |
| Space | Rear brake. The longer you hold it while steering, the further the back slides out |
| C | Stand up on the pegs, or sit down. Standing gives more grip, less slip and no wobble |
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
6. For the ground, set `Motorcycle.ground_kind` to a function that takes a position and returns the number of the terrain texture there. Without it the back wheel never wobbles.

7. To put luggage on it, call `attach(node)` on every PC, as `game/level.gd` does with the bags.

The F1 test menu has "Bring a bike to me".

## How it works

- `motorcycle.gd` has its own physics: three rays per wheel, a spring that stiffens as it is pressed in, a nose that dives under braking, and grip limited by the slope. How hard it corners and how far it leans are separate numbers. The back slips out a little in corners, more on the throttle or the brakes, and much further with Space. It builds up over `slip_build` seconds and fades over `slip_fade`. That swings the bike around its front wheel. All riding goes through `drive(throttle, steer, skid, delta)`.
- Above `wobble_from` the back wheel and the tail wobble a little on sand and snow, with the rider sitting. Only those parts of the model move, not the bike itself or the rider.
- The rider's PC moves the bike, and the host decides who rides it. A parked bike does not move.
- Other modules hear about it through `Events.ride_started`, `ride_ended` and `rider_thrown`. `Events.wheel_rolled` tells where each wheel touches the ground, which the world module turns into dust and tyre marks.
- `data/*.tres` holds the numbers for a bike: speed, brakes, grip, suspension, where the rider sits, and how hard a crash has to be. To add a bike, add a data file and a scene that inherits `motorcycle.tscn` with another model.
- The model is built by `models/build_rally_bike.py`. Every part is its own node, so Step 7 can swap parts and repaint `PaintMain` and `PaintSecond`. The script needs the nodes `Steering`, `ForkLower`, `FrontWheel`, `Swingarm`, `RearWheel`, `Tail` and `Kickstand`.
