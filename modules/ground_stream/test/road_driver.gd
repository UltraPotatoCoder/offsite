class_name RoadDriver
extends RefCounted
## Rides a bike along points in the world, for tests.

var line := PackedVector2Array()
var at := 0


static func road(number: int, from: float, to: float, map_middle: Vector2, aside := 0.0) -> PackedVector2Array:
	var points: PackedVector3Array = (load("res://modules/world/data/paths.res") as MapPaths).roads[number]["points"]
	var found := PackedVector2Array()
	var along := 0.0
	for i in points.size() - 1:
		if i > 0:
			along += Vector2(points[i].x - points[i - 1].x, points[i].z - points[i - 1].z).length()
		if along >= minf(from, to) and along <= maxf(from, to):
			var way := Vector2(points[i + 1].x - points[i].x, points[i + 1].z - points[i].z).normalized()
			found.append(Vector2(points[i].x, points[i].z) + map_middle + way.orthogonal() * aside)
	if from > to:
		found.reverse()
	return found


func start(world: World) -> Transform3D:
	var way := line[1] - line[0]
	var place := WorldOrigin.to_here(Vector3(line[0].x, 0.0, line[0].y))
	place.y = world.ground_height(place)
	return Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.y)), place)


## Returns false once it stands still at the end.
func ride(bike: Motorcycle, most: float, delta: float) -> bool:
	var place := WorldOrigin.to_world(bike.global_position)
	var here := Vector2(place.x, place.z)
	while at < line.size() - 1 and here.distance_squared_to(line[at + 1]) < here.distance_squared_to(line[at]):
		at += 1
	var speed := maxf(bike.get_speed(), 0.0)
	var left := here.distance_to(line[at])
	for k in range(at, line.size() - 1):
		left += line[k].distance_to(line[k + 1])
	var k := mini(at + 1, line.size() - 1)
	while k < line.size() - 1 and here.distance_to(line[k]) < 4.0 + speed * 0.45:
		k += 1
	var gap := line[k] - here
	if gap.length() < 1.0 or at == line.size() - 1:
		left = 0.0
	var ahead := -bike.global_basis.z
	var bend := 2.0 * gap.dot(Vector2(-ahead.z, ahead.x).normalized()) / maxf(gap.length_squared(), 1.0)
	var steer := clampf(bend * speed * speed / maxf(minf(speed * speed / 2.2, 14.0), 0.5), -1.0, 1.0)
	var wanted := minf(most, sqrt(2.0 * 4.0 * left))
	var i := at
	while i + 6 < line.size() and i - at < 12:
		var curve := absf((line[i + 3] - line[i]).angle_to(line[i + 6] - line[i + 3])) / maxf(line[i].distance_to(line[i + 3]), 1.0)
		wanted = minf(wanted, sqrt(5.0 / maxf(curve, 0.0001)) + (i - at) * 1.0)
		i += 1
	bike.drive(clampf((wanted - speed) * 0.6, -1.0, 1.0) if left > 0.0 else (-1.0 if speed > 0.3 else 0.0), steer if left > 0.0 else 0.0, false, delta)
	return left > 0.0 or speed > 0.3
