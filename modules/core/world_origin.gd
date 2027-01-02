class_name WorldOrigin
## Where 0, 0, 0 of this PC's scene is in the world. Each PC keeps its scene close to its own
## player, so a position only means the same to another PC as a place in the world.
##
## When it changes, Events.world_moved tells everybody who remembers a position.

static var offset := Vector3.ZERO


static func to_world(here: Vector3) -> Vector3:
	return here + offset


static func to_here(world: Vector3) -> Vector3:
	return world - offset
