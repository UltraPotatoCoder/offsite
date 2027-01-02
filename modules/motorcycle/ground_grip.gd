class_name GroundGrip
extends RefCounted
## How the bike rides on each kind of ground. The numbers of the grounds are the ones that
## [member Motorcycle.ground_kind] gives. Dirt is the one all others are compared with.

## Each is: how well the tyres pull and brake, how well they hold in a corner, how much the
## ground slows the wheels in m/s², and how far the back slips out.
const DIRT_KIND := 2
const DIRT := Vector4(1.0, 1.0, 0.0, 1.0)
const ROAD := Vector4(1.1, 1.1, 0.0, 0.5)
const KINDS: Dictionary[int, Vector4] = {
	0: Vector4(0.95, 0.95, 0.2, 1.1),  # grass
	1: Vector4(0.9, 0.9, 0.2, 1.2),  # needles
	2: DIRT,
	3: Vector4(1.05, 1.0, 0.1, 0.8),  # rock
	4: Vector4(0.75, 0.7, 1.0, 1.4),  # sand
	5: Vector4(1.05, 1.0, 0.1, 0.8),  # red rock
	6: Vector4(0.65, 0.55, 2.2, 1.7),  # mud
	7: Vector4(0.65, 0.5, 0.9, 1.9),  # snow
	8: ROAD,
	9: Vector4(0.9, 0.85, 0.1, 1.3),  # gravel
	10: Vector4(0.95, 0.95, 0.2, 1.1),  # dry grass
	11: Vector4(0.9, 0.85, 0.3, 1.2),  # rubble
}
## A wheel that touches something that is not the ground is on a bridge.
const BRIDGE := -1
## Stones under water are slippery, and fully so at this depth in metres.
const SLIPPERY_DEPTH := 0.3
const WATER := Vector4(0.8, 0.7, 1.0, 1.3)


## [param depth] is how deep the wheel stands in water.
static func of(kind: int, depth: float) -> Vector4:
	var ground: Vector4 = ROAD if kind == BRIDGE else KINDS.get(kind, DIRT)
	return ground * Vector4.ONE.lerp(WATER, clampf(depth / SLIPPERY_DEPTH, 0.0, 1.0))
