class_name VillaConfig
extends Resource
## Who lives in the villa and who attacks each night. Edit data/config/villa.tres.

@export_group("Guards")
@export var guard: MonsterConfig
## Monsters that stay at the villa at night, if there is room for them.
@export var guard_count := 3
## Never more monsters than this at once.
@export var most_monsters := 25
## New monsters appear at least this far from Alex when they can.
@export var spawn_distance := 20.0

@export_group("Night attack")
## Night 1, 2, 3...
@export var nights: Array[NightPlan] = []
## After the last one, in Free Roam, these nights come round again.
@export var repeated_nights := 4
## They leave the villa in groups of this size.
@export var group_size := 3
## Seconds from one group to the next, on the first and on the last night.
@export var group_gap := Vector2(16.0, 8.0)
## Extra damage for each night after the first: 0.04 is 4%.
@export var damage_per_night := 0.04
## Monsters killed by day are missing at night, up to this share of them.
@export_range(0.0, 1.0) var most_missing := 0.3334
## With two sides, groups go round by a place this far behind the house.
@export var far_side_distance := 34.0


func plan_on(night: int) -> NightPlan:
	if night <= nights.size():
		return nights[night - 1]
	return nights[nights.size() - repeated_nights + (night - nights.size() - 1) % repeated_nights]


func strength_on(night: int) -> float:
	return 1.0 + damage_per_night * (mini(night, nights.size()) - 1)


func group_gap_on(night: int) -> float:
	return lerpf(group_gap.x, group_gap.y, clampf(float(night - 1) / maxi(nights.size() - 1, 1), 0.0, 1.0))


func guards_on(night: int) -> int:
	var plan := plan_on(night)
	return clampi(most_monsters - plan.count() - (1 if plan.boss != null else 0), 0, guard_count)
