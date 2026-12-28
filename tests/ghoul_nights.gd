extends RefCounted
## Nights with nothing but ghouls, for the tests of what ghouls do. The real
## nights have their own test, nights_test.gd.

const COUNTS: Array[int] = [3, 5, 7, 9, 12, 15, 18]


## Keep what this returns for as long as the game should use it.
static func use() -> VillaConfig:
	var villa: VillaConfig = load("res://data/config/villa.tres")
	var plans: Array[NightPlan] = []
	for count in COUNTS:
		var plan := NightPlan.new()
		plan.attackers[villa.guard] = count
		plans.append(plan)
	villa.nights = plans
	return villa
