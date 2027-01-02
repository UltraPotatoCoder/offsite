class_name BikeData
extends Resource
## How one kind of motorcycle rides. To add a bike, make a new file in
## modules/motorcycle/data and a scene that inherits motorcycle.tscn with its own model.

@export var display_name: String

@export_group("Engine and brakes")
@export_range(5.0, 80.0, 0.5, "suffix:m/s") var top_speed: float = 30.0
@export_range(1.0, 20.0, 0.1, "suffix:m/s²") var acceleration: float = 8.0
## Both brakes together. The tyres have to hold it, see [member braking_grip].
@export_range(1.0, 25.0, 0.1, "suffix:m/s²") var braking: float = 13.0
## The rear brake alone, which also makes the back slide out.
@export_range(1.0, 20.0, 0.1, "suffix:m/s²") var rear_braking: float = 7.0
@export_range(0.5, 10.0, 0.1, "suffix:m/s") var reverse_speed: float = 2.5

@export_group("Fuel")
@export_range(1.0, 40.0, 0.5, "suffix:l") var tank_size: float = 12.0
## On full throttle at top speed. A full tank then lasts [member tank_size] / this minutes.
@export_range(0.05, 10.0, 0.05, "suffix:l/min") var full_fuel: float = 1.0
## With someone on it and the throttle closed.
@export_range(0.0, 1.0, 0.01, "suffix:l/min") var idle_fuel: float = 0.03

@export_group("Handling")
# All grip is compared with gravity.
## How steep it climbs. Above 1 that is more than 45°.
@export_range(0.1, 2.0, 0.05) var grip: float = 1.1
@export_range(0.1, 2.0, 0.05) var braking_grip: float = 1.4
## How hard it corners.
@export_range(0.1, 3.0, 0.05) var cornering_grip: float = 1.7
@export_range(1.0, 10.0, 0.1, "suffix:m") var turning_radius: float = 2.2
## How quickly it goes into a corner and comes back out.
@export_range(2.0, 20.0, 0.5) var agility: float = 13.0
## How far it leans in a corner. 1 is what a real bike needs, and less is only for looks:
## it does not change how well it turns.
@export_range(0.0, 1.0, 0.05) var lean_amount: float = 0.5

@export_group("Slip and wobble")
## Seconds of pushing hard before the back slips fully, in a corner, on the throttle, on
## the brakes and with Space.
@export_range(0.1, 5.0, 0.1, "suffix:s") var slip_build: float = 1.0
## Seconds for a full slip to fade once the rider eases off.
@export_range(0.1, 5.0, 0.1, "suffix:s") var slip_fade: float = 0.5
## The most the back slides out in a hard corner on full throttle. Less throttle, less slip.
## Space slides it out much further.
@export_range(0.0, 30.0, 0.5, "suffix:°") var rear_slip: float = 11.0
## Above this speed the back wheel and the tail start to wobble, on sand and snow with the
## rider sitting. The rest of the bike stays still.
@export_range(5.0, 80.0, 0.5, "suffix:m/s") var wobble_from: float = 19.5
## How far they turn to each side at top speed. 1° moves the wheel about a centimetre.
@export_range(0.0, 10.0, 0.05, "suffix:°") var wobble: float = 0.75
@export_range(0.5, 6.0, 0.1, "suffix:Hz") var wobble_rate: float = 2.2
## Grip when standing on the pegs, compared with sitting.
@export_range(1.0, 2.0, 0.05) var standing_grip: float = 1.2
## How much of the slip is left when standing.
@export_range(0.0, 1.0, 0.05) var standing_slip: float = 0.3

@export_group("Suspension")
## How far a wheel can move up from where it normally sits.
@export_range(0.02, 0.4, 0.01, "suffix:m") var bump_travel: float = 0.2
## How far a wheel can hang down. More makes the springs softer.
@export_range(0.02, 0.4, 0.01, "suffix:m") var droop_travel: float = 0.13
## How much the springs stiffen near the end of their travel.
@export_range(0.0, 5.0, 0.1) var progression: float = 1.5
## Slows the wheel on its way up, over a bump.
@export_range(0.0, 20.0, 0.5) var bump_damping: float = 4.0
## Slows it on the way back down, so the bike does not bounce.
@export_range(0.0, 20.0, 0.5) var rebound_damping: float = 7.0

@export_group("Water")
## The deepest water it can cross. By default that is up to the top of the tank.
@export_range(0.0, 2.0, 0.05, "suffix:m") var wading_depth: float = 1.1

@export_group("Rider")
@export var seat_position := Vector3(0.0, 0.87, 0.2)
## The right-hand grip. The left one is mirrored.
@export var grip_position := Vector3(0.355, 1.232, -0.318)
## The right-hand footpeg. The left one is mirrored.
@export var peg_position := Vector3(0.215, 0.378, 0.13)

@export_group("Crashing")
## Hitting something this hard throws the rider off. A lighter hit only shakes the bike, and
## a harder one throws them further.
@export_range(1.0, 40.0, 0.5, "suffix:m/s") var crash_speed: float = 9.0
## Landing this hard does too. Standing on the pegs allows a harder landing.
@export_range(1.0, 40.0, 0.5, "suffix:m/s") var landing_speed: float = 15.0
