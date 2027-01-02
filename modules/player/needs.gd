class_name Needs
extends RefCounted
## Food, water and being sick. Each PC keeps its own player's. See capsule_player.gd for health.

const FULL := 100.0
## How long a full bar lasts, in real minutes. A day in the game is 48.
const FOOD_MINUTES := 60.0
const WATER_MINUTES := 40.0
## Running makes both go down this much faster, and sleeping slower.
const RUNNING := 1.6
const SLEEPING := 0.5
## Health lost per second while food is at 0, and again while water is.
const EMPTY_DAMAGE := 0.15
const SICK_DAMAGE := 0.4
## Drinking more while already sick makes it last longer, up to this.
const MAX_SICK_SECONDS := 180.0
## What a few gulps straight from a river do.
const RIVER_WATER := 30.0
const RIVER_SICKNESS := 60.0
## With a bar fuller than this, eating or drinking would be a waste.
const FULL_ENOUGH := 95.0
## The least of both that somebody wakes up with after dying.
const AFTER_DYING := 50.0

var food := FULL
var water := FULL
## How much longer the player is sick.
var sick_seconds := 0.0


## Call it all the time. [param effort] is 1 normally. Returns how much health it costs.
func pass_time(seconds: float, effort := 1.0) -> float:
	_use_up(seconds, effort)
	var damage := 0.0
	if food <= 0.0:
		damage += EMPTY_DAMAGE * seconds
	if water <= 0.0:
		damage += EMPTY_DAMAGE * seconds
	damage += SICK_DAMAGE * minf(seconds, sick_seconds)
	sick_seconds = maxf(sick_seconds - seconds, 0.0)
	return damage


## A whole night at once. [param seconds] is how long it would take awake.
func sleep(seconds: float) -> void:
	_use_up(seconds, SLEEPING)
	sick_seconds = 0.0


## Nobody gets better while they are hungry, thirsty or sick.
func can_heal() -> bool:
	return food > 0.0 and water > 0.0 and sick_seconds <= 0.0


func use(item: ItemData) -> void:
	_take(item.food, item.water, item.sickness)


func drink_from_river() -> void:
	_take(0.0, RIVER_WATER, RIVER_SICKNESS)


## Why using this item would be a waste now, or empty when it helps.
func refusal(item: ItemData, is_hurt: bool) -> String:
	if (item.food > 0.0 and food < FULL_ENOUGH) or (item.water > 0.0 and water < FULL_ENOUGH) or (item.heals > 0.0 and is_hurt):
		return ""
	if item.food > item.water:
		return "You're not hungry"
	return "You're not thirsty" if item.water > 0.0 else "You're not hurt"


func wake_after_dying() -> void:
	food = maxf(food, AFTER_DYING)
	water = maxf(water, AFTER_DYING)
	sick_seconds = 0.0


func to_values() -> Dictionary:
	return { "food": food, "water": water, "sick_seconds": sick_seconds }


func from_values(values: Dictionary) -> void:
	food = values.get("food", FULL)
	water = values.get("water", FULL)
	sick_seconds = values.get("sick_seconds", 0.0)


func _take(more_food: float, more_water: float, sickness: float) -> void:
	food = minf(food + more_food, FULL)
	water = minf(water + more_water, FULL)
	sick_seconds = minf(sick_seconds + sickness, maxf(MAX_SICK_SECONDS, sick_seconds))


func _use_up(seconds: float, effort: float) -> void:
	food = maxf(food - FULL / (FOOD_MINUTES * 60.0) * seconds * effort, 0.0)
	water = maxf(water - FULL / (WATER_MINUTES * 60.0) * seconds * effort, 0.0)
