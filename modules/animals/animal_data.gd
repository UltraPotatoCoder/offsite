class_name AnimalData
extends Resource
## One kind of animal. To add one, duplicate a file in modules/animals/data, give it a new id,
## and add it to Kinds in wildlife.tscn.

@export var id: StringName ## Unique and lowercase.
@export var display_name := ""
@export var shape: AnimalShape
@export var health := 50.0

@export_group("Moving")
@export var walk_speed := 1.3 ## In m/s. The player walks 3 and runs 6.5.
@export var run_speed := 10.0
@export var turn_speed := 5.0 ## In radians per second.
@export var steepest := 0.9 ## The steepest slope it takes. 1 is 45 degrees.
@export var wade_depth := 0.4 ## The deepest water it walks into, in metres.
@export var roam_range := 25.0 ## How far it wanders from the middle of its group.

@export_group("Senses")
@export var sight := 60.0
@export_range(0.0, 360.0) var sight_angle := 280.0
@export var hearing := 1.0 ## 2 hears everything from twice as far.

@export_group("Running away")
@export var fears: Array[StringName] = [] ## Kinds it runs from: player, or the id of an animal.
@export var flee_distance := 35.0 ## It only watches things that are further away than this.
@export var safe_distance := 90.0 ## Far enough to stop running.
@export var zigzag := 0.0 ## How sharply it dodges while it runs, in degrees.

@export_group("Attacking")
@export var hunts: Array[StringName] = [] ## Kinds it attacks: player, or the id of an animal.
@export var damage := 0.0 ## Per bite. The player has 100 health.
@export var bite_reach := 1.8
@export var bite_pause := 1.3 ## Seconds between two bites.
@export var chase_seconds := 18.0 ## How long it can keep running after something.
@export var rest_seconds := 15.0 ## How long it leaves everybody alone after that.
@export_range(0.0, 1.0) var flees_below := 0.3 ## With less than this part of its health it runs.

@export_group("Where it lives")
## The kinds of ground it appears on: 0 grass, 1 pine needles, 2 dirt, 3 rock, 4 sand,
## 5 red rock, 6 mud, 7 snow, 8 asphalt, 9 gravel, 10 dry grass, 11 rubble.
@export var grounds: Array[int] = [0]
@export var groups_near := 2 ## Groups around each player.
@export var group_size := Vector2i(2, 4) ## Fewest and most in a group.
@export var appears_from := 130.0 ## Never appears closer to a player than this, in metres.
