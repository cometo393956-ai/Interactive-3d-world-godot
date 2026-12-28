class_name NightPlan
extends Resource
## Who attacks on one night. One file per night in data/nights/.

enum Event { NONE, FOG, BLIZZARD, BLOOD_MOON }

@export var attackers: Dictionary[MonsterConfig, int] = {}
## Comes last. Empty means no boss.
@export var boss: MonsterConfig
## 2 sends every other group round to the far side of the house.
@export_range(1, 2) var sides := 1
@export var event := Event.NONE
## What the owl says the evening before.
@export_multiline var warning := ""


func count() -> int:
	var total := 0
	for kind in attackers:
		total += attackers[kind]
	return total


## All normal attackers in the order they set out, with the kinds mixed.
func marching_order() -> Array[MonsterConfig]:
	var order: Array[MonsterConfig] = []
	var left := attackers.duplicate()
	for i in count():
		# The kind that is furthest behind its share goes next.
		var best: MonsterConfig = null
		for kind: MonsterConfig in left:
			if best == null or float(left[kind]) / attackers[kind] > float(left[best]) / attackers[best]:
				best = kind
		left[best] -= 1
		order.append(best)
	return order
