class_name AnimalShape
extends Resource
## What an animal on four legs looks like. AnimalBody builds the model from these numbers, so a
## new animal needs no new model. Sizes are in metres.

@export var leg_length := 0.8
@export var leg_thickness := 0.06
@export var body_length := 1.2
@export var body_width := 0.36
@export var body_height := 0.44
@export var neck_length := 0.5
@export var neck_thickness := 0.2
@export_range(0.0, 90.0) var neck_angle := 55.0 ## How far up it holds its neck, in degrees.
@export var head_length := 0.34
@export var head_width := 0.17
@export var ear_length := 0.16
@export var tail_length := 0.15
@export var tail_thickness := 0.06
@export_range(-90.0, 90.0) var tail_angle := -30.0 ## Up is positive, in degrees.
@export var has_antlers := false ## Only some members of a herd get them.
@export var hops := false ## Moves both legs of a pair together, like a rabbit.

@export_group("Colours")
@export var coat := Color("9a6a3f")
@export var belly := Color("d9c3a0")
@export var legs := Color("6f4a2d")
@export var tail := Color("f0e8d8")
@export var nose := Color("2a211c")
