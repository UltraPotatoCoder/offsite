class_name FoliageKind
extends Resource
## One kind of tree, bush or rock: how it looks near and far, and what you bump into.
## A new kind is one new file in the kinds folder. Its file name is its name.

@export_group("Models")
## The full model, up to near_until metres from the camera.
@export var near_model: Mesh
@export var near_until := 85.0
## The simple model, from there up to simple_until.
@export var simple_model: Mesh
@export var simple_until := 330.0
## The last part of that range in which it grows from nothing, 0 to 1. For kinds without a
## picture, so they do not pop up.
@export_range(0.0, 1.0) var grow_in := 0.0

@export_group("Far picture")
## A sheet with pictures. Leave it empty for small things, which are not drawn further away.
@export var sheet: Texture2D
@export var sheet_columns := 4
## Which picture on the sheet, row by row from 0.
@export var picture := 0
## The width of the picture in metres, for a size of 1.
@export var picture_width := 10.0
@export var picture_until := 4000.0
## Smaller ones than this get no picture.
@export var picture_from_size := 0.0

@export_group("Solid")
## What you bump into, or nothing.
@export var shape: Shape3D
## The middle of that shape, in metres above the ground.
@export var shape_up := 0.0
