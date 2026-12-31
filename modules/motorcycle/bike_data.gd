class_name BikeData
extends Resource
## How one kind of motorcycle rides. To add a bike, make a new file in
## modules/motorcycle/data and a scene that inherits motorcycle.tscn with its own model.

@export var display_name: String

@export_group("Engine and brakes")
@export_range(5.0, 80.0, 0.5, "suffix:m/s") var top_speed: float = 30.0
@export_range(1.0, 20.0, 0.1, "suffix:m/s²") var acceleration: float = 8.0
@export_range(1.0, 20.0, 0.1, "suffix:m/s²") var braking: float = 11.0
@export_range(0.5, 10.0, 0.1, "suffix:m/s") var reverse_speed: float = 2.5

@export_group("Handling")
## How hard the tyres hold, compared with gravity. Above 1 it climbs slopes steeper than 45°.
@export_range(0.1, 2.0, 0.05) var grip: float = 1.1
@export_range(1.0, 10.0, 0.1, "suffix:m") var turning_radius: float = 3.0
## How far a wheel can move up from where it normally sits.
@export_range(0.02, 0.4, 0.01, "suffix:m") var bump_travel: float = 0.16
## How far a wheel can hang down.
@export_range(0.02, 0.4, 0.01, "suffix:m") var droop_travel: float = 0.12

@export_group("Rider")
@export var seat_position := Vector3(0.0, 0.87, 0.2)
## The right-hand grip. The left one is mirrored.
@export var grip_position := Vector3(0.355, 1.232, -0.318)
## The right-hand footpeg. The left one is mirrored.
@export var peg_position := Vector3(0.215, 0.378, 0.13)

@export_group("Crashing")
## Hitting something this hard throws the rider off.
@export_range(1.0, 40.0, 0.5, "suffix:m/s") var crash_speed: float = 9.0
## Landing this hard does too.
@export_range(1.0, 40.0, 0.5, "suffix:m/s") var landing_speed: float = 15.0
