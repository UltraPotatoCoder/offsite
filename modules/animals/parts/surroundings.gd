class_name Surroundings
extends RefCounted
## What things that walk by themselves can ask about the land. They can't stand on solid
## ground, because only the ground around this PC's own player is solid.

const SOLID_LAYER := 1
## Anything flatter than this is ground, not a wall.
const WALL_NORMAL := 0.6

## Takes a position and returns how high the ground is there.
var ground_height := Callable()
## Takes a position and returns the surface of the water. Without it there is no water.
var water_height := Callable()
## Takes a position and returns the number of the kind of ground. Without it that is always -1.
var ground_kind := Callable()
## Where walls are looked for. Without it there are none.
var space: World3D


func height(place: Vector3) -> float:
	return ground_height.call(place) if ground_height.is_valid() else 0.0


## How deep the water is, or less than 0 on dry land.
func depth(place: Vector3) -> float:
	return water_height.call(place) - height(place) if water_height.is_valid() else -INF


func kind(place: Vector3) -> int:
	return ground_kind.call(place) if ground_kind.is_valid() else -1


## How steep it is from one place to another: 1 is 45 degrees, up or down.
func slope(from: Vector3, to: Vector3) -> float:
	var apart := Vector2(to.x - from.x, to.z - from.z).length()
	return absf(height(to) - height(from)) / maxf(apart, 0.01)


## True when a wall, rock or tree stands between two points. Call it from _physics_process.
func is_blocked(from: Vector3, to: Vector3) -> bool:
	if space == null:
		return false
	var hit := space.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, SOLID_LAYER))
	return not hit.is_empty() and absf(hit["normal"].y) < WALL_NORMAL


## True when nothing stands on or over this place. Call it from _physics_process.
func is_open(place: Vector3) -> bool:
	if space == null:
		return true
	var ground := Vector3(place.x, height(place), place.z)
	var query := PhysicsRayQueryParameters3D.create(ground + Vector3.UP * 30.0, ground + Vector3.UP * 0.6, SOLID_LAYER)
	return space.direct_space_state.intersect_ray(query).is_empty()


## True when no hill is in the way.
func can_see(from: Vector3, to: Vector3) -> bool:
	for part: float in [0.2, 0.4, 0.6, 0.8]:
		var place := from.lerp(to, part)
		if height(place) > place.y:
			return false
	return true
