class_name VillaMonsters
extends Node3D
## Fills the villa grounds every morning with its guards and that night's
## attackers, and passes the alarm between monsters. Those killed by day are
## missing from that night's attack, up to a limit.

signal monster_died(monster: Monster)
signal boss_came(boss: Monster)

# Metres between the groups' lanes, and between two monsters of a group.
const LANE := 5.0
const RANK := 1.6

@export var config: VillaConfig
@export var clock: GameClock
@export var villa: Villa
@export var house: House
@export var player: Player
@export var nav_ground: NavGround
@export var dens: Dens

## The monsters live here. False until the walkable ground is known.
var is_ready := false
## Tonight's boss, once it has come. Null when there is none.
var boss: Monster

var _all: Array[Monster] = []
# The kinds killed since the morning.
var _killed_by_day: Array[MonsterConfig] = []


func _ready() -> void:
	if not nav_ground.is_walkable:
		await nav_ground.walkable
	_refill()
	is_ready = true
	clock.phase_changed.connect(_on_phase_changed)
	if clock.is_night():
		_gather_attack()


func living() -> Array[Monster]:
	return _all.duplicate()


## Those that march to the house tonight, wherever they are now.
func attackers() -> Array[Monster]:
	return _all.filter(func(monster: Monster) -> bool: return monster.marches)


func plan() -> NightPlan:
	return config.plan_on(clock.day)


## Puts tonight's attackers on their way, the first group closest to the
## house. distance: metres from the house of the first and last group.
func rush_house(distance: Vector2) -> void:
	var map := get_world_3d().navigation_map
	var rushing := attackers()
	var toward := villa.global_position - house.global_position
	toward = Vector3(toward.x, 0.0, toward.z).normalized()
	var last_group := maxi(ceili(float(rushing.size()) / config.group_size) - 1, 1)
	for i in rushing.size():
		@warning_ignore("integer_division")
		var group := i / config.group_size
		var ahead := lerpf(distance.x, distance.y, float(group) / last_group)
		var side := (i % config.group_size) * RANK + (group % 3 - 1) * LANE
		var way := toward if rushing[i].march_via == Vector3.INF else -toward
		var spot := house.global_position + way * ahead + way.cross(Vector3.UP) * side
		spot.y = villa.ground.height_at(spot.x, spot.z)
		rushing[i].march_via = Vector3.INF
		rushing[i].rush_from(rushing[i].starting_place(NavigationServer3D.map_get_closest_point(map, spot)))


func _on_phase_changed(phase: GameClock.Phase) -> void:
	if phase == GameClock.Phase.DAY:
		_refill()
	elif phase == GameClock.Phase.NIGHT:
		_gather_attack()


## Morning: everybody who should live here does.
func _refill() -> void:
	_killed_by_day.clear()
	boss = null
	for monster in _all.duplicate():
		monster.marches = false
		if monster.config.is_boss:
			_all.erase(monster)
			monster.leave_for_good()
	var wanted := plan().marching_order()
	for i in config.guards_on(clock.day):
		wanted.append(config.guard)
	_bring_to(wanted)
	for monster in _all:
		monster.rest(config.strength_on(clock.day))
	if not clock.is_night():
		_mark_attackers(plan().marching_order())


## Nightfall: enough attackers, whatever Alex did by day, and the boss.
func _gather_attack() -> void:
	var tonight := plan()
	var order := tonight.marching_order()
	var most_missing := floori(tonight.count() * config.most_missing)
	for kind in _killed_by_day:
		var place := order.rfind(kind)
		if place >= 0 and most_missing > 0:
			order.remove_at(place)
			most_missing -= 1
	if dens.is_portal_broken():
		order.resize(order.size() - roundi(tonight.count() * dens.config.portal_share))
	_mark_attackers(order)
	if tonight.boss != null:
		boss = _spawn(tonight.boss, villa.random_spot(player.global_position, config.spawn_distance))
		boss.marches = true
		boss.march_delay = _delay_of(order.size() + config.group_size)
		boss_came.emit(boss)


## Chooses who of those that live here marches tonight, in this order, and
## brings in the ones that are missing at nightfall.
func _mark_attackers(order: Array[MonsterConfig]) -> void:
	for monster in _all:
		monster.marches = false
	for i in order.size():
		var chosen: Monster = null
		for monster in _all:
			if monster.config == order[i] and not monster.marches:
				chosen = monster
				break
		if chosen == null:
			if _all.size() >= config.most_monsters:
				_dismiss_guard()
			chosen = _spawn(order[i], villa.random_spot(player.global_position, config.spawn_distance))
		chosen.marches = true
		chosen.march_delay = _delay_of(i)
		@warning_ignore("integer_division")
		var goes_round := plan().sides > 1 and (i / config.group_size) % 2 == 1
		chosen.march_via = _far_side() if goes_round else Vector3.INF


func _delay_of(place: int) -> float:
	@warning_ignore("integer_division")
	return place / config.group_size * config.group_gap_on(clock.day)


## Behind the house, seen from the villa.
func _far_side() -> Vector3:
	var away := house.global_position - villa.global_position
	var spot := house.global_position + Vector3(away.x, 0.0, away.z).normalized() * config.far_side_distance
	spot.y = villa.ground.height_at(spot.x, spot.z)
	return spot


## Spawns and removes until exactly these kinds live here.
func _bring_to(wanted: Array[MonsterConfig]) -> void:
	var missing := wanted.duplicate()
	for monster in _all.duplicate():
		var place := missing.find(monster.config)
		if place >= 0:
			missing.remove_at(place)
		else:
			_all.erase(monster)
			monster.queue_free()
	for kind: MonsterConfig in missing:
		_spawn(kind, villa.random_spot(player.global_position, config.spawn_distance))


func _dismiss_guard() -> void:
	for monster in _all:
		if not monster.marches and not monster.is_hunting():
			_all.erase(monster)
			monster.queue_free()
			return


func _spawn(kind: MonsterConfig, at: Vector3) -> Monster:
	var monster: Monster = kind.scene.instantiate()
	monster.config = kind
	monster.strength = config.strength_on(clock.day)
	monster.clock = clock
	monster.villa = villa
	monster.house = house
	monster.player = player
	monster.position = to_local(monster.starting_place(at))
	monster.rotation.y = randf() * TAU
	monster.alarmed.connect(_on_alarmed)
	monster.died.connect(_on_died.bind(monster))
	add_child(monster)
	_all.append(monster)
	return monster


func _on_died(monster: Monster) -> void:
	_all.erase(monster)
	if not clock.is_night():
		_killed_by_day.append(monster.config)
	monster_died.emit(monster)


func _on_alarmed(source: Monster) -> void:
	for monster in _all.duplicate():
		if monster.global_position.distance_to(source.global_position) <= source.config.alert_radius:
			monster.alert()
