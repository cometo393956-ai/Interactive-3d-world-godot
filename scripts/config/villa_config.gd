class_name VillaConfig
extends Resource
## Who lives in the villa and who attacks each night. Edit data/config/villa.tres.

@export var monster: MonsterConfig
## Monsters that stay to guard the villa at night.
@export var guard_count := 3
## New monsters appear at least this far from Alex when they can.
@export var spawn_distance := 20.0

@export_group("Night attack")
## Monsters that march to the house on night 1, 2, 3... The last number is
## used for every later night. With the guards, stay at 25 or less.
@export var marchers_by_night: Array[int] = [3, 5, 7, 9, 12, 15, 18]
## They leave the villa in groups of this size.
@export var group_size := 3
## Seconds from one group to the next.
@export var group_gap := 18.0
## Extra health and damage for each night after the first: 0.06 is 6%.
@export var strength_per_night := 0.06


func marchers_on(night: int) -> int:
	return marchers_by_night[clampi(night - 1, 0, marchers_by_night.size() - 1)]


func strength_on(night: int) -> float:
	return 1.0 + strength_per_night * (night - 1)
