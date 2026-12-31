# motorcycle

Riding, parts, paint and the dashboard.

Part of: Player side.

Test scene: `test/bike_test.tscn` (F6), with hills, bumps, a ramp, a kerb and a wall. The basic bike is here. Step 3 adds luggage, fuel, the dashboard, dust and different grip per ground.

## Controls

| Key | On the bike |
| --- | --- |
| E | Get on, and get off when slow |
| W | Throttle |
| S | Brake, then roll back |
| A, D | Steer |
| Space | Rear brake, for skids and tight turns |
| Mouse | Look around |
| V | Third or first person |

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

The F1 test menu has "Bring a bike to me".

## How it works

- `motorcycle.gd` has its own physics: three rays per wheel, a spring each, and grip limited by the slope. All riding goes through `drive(throttle, steer, skid, delta)`.
- The rider's PC moves the bike, and the host decides who rides it. A parked bike does not move.
- Other modules hear about it through `Events.ride_started`, `ride_ended` and `rider_thrown`.
- `data/*.tres` holds the numbers for a bike: speed, brakes, grip, suspension, where the rider sits, and how hard a crash has to be. To add a bike, add a data file and a scene that inherits `motorcycle.tscn` with another model.
- The model is built by `models/build_rally_bike.py`. Every part is its own node, so Step 7 can swap parts and repaint `PaintMain` and `PaintSecond`. The script needs the nodes `Steering`, `ForkLower`, `FrontWheel`, `Swingarm`, `RearWheel` and `Kickstand`.
