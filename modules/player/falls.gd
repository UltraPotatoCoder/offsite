class_name Falls
extends RefCounted
## How hard falls hurt. Every fall goes through here, on foot and off the bike.

## Landing slower than this, in m/s, does nothing. It is a drop of about 3 m.
const SAFE_SPEED := 7.5
## Landing faster than this knocks you down. It is a drop of about 4.5 m.
const KNOCK_DOWN_SPEED := 9.5
const DAMAGE_PER_SPEED := 2.0
const MAX_DAMAGE := 35.0


## Health lost when hitting something at [param impact] m/s. [param protection] goes from
## 0 for plain clothes to 1 for full protection. Step 7 sets it from the gear you wear.
static func damage(impact: float, protection := 0.0) -> float:
	var hurt := clampf((impact - SAFE_SPEED) * DAMAGE_PER_SPEED, 0.0, MAX_DAMAGE)
	return hurt * (1.0 - clampf(protection, 0.0, 1.0))
