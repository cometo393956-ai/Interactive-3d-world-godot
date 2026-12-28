class_name VillaMonsters
extends Node3D
## Fills the villa grounds every morning with its guards and that night's
## attackers, and passes the alarm between monsters. One killed by day is
## missing from that night's attack.

signal monster_died

# Metres between the groups' lanes, and between two monsters of a group.
const LANE := 5.0
const RANK := 1.6

@export var config: VillaConfig
@export var clock: GameClock
@export var villa: Villa
@export var house: House
@export var player: Player
@export var nav_ground: NavGround

## The monsters live here. False until the walkable ground is known.
var is_ready := false

## One place per monster; null while it is dead.
var _places: Array[Monster] = []


func _ready() -> void:
	if not nav_ground.is_walkable:
		await nav_ground.walkable
	_refill()
	is_ready = true
	clock.phase_changed.connect(_on_phase_changed)


func living() -> Array[Monster]:
	return _places.filter(func(monster: Monster) -> bool: return monster != null)


## Those that march to the house tonight, wherever they are now.
func attackers() -> Array[Monster]:
	return living().filter(func(monster: Monster) -> bool: return monster.marches)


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
		var spot := house.global_position + toward * ahead + toward.cross(Vector3.UP) * side
		spot.y = villa.ground.height_at(spot.x, spot.z)
		rushing[i].rush_from(NavigationServer3D.map_get_closest_point(map, spot))


func _on_phase_changed(phase: GameClock.Phase) -> void:
	if phase == GameClock.Phase.DAY:
		_refill()


func _refill() -> void:
	var marchers := config.marchers_on(clock.day)
	var strength := config.strength_on(clock.day)
	_places.resize(maxi(marchers + config.guard_count, _places.size()))
	for i in _places.size():
		if _places[i] == null:
			_places[i] = _spawn(villa.random_spot(player.global_position, config.spawn_distance), strength)
			_places[i].died.connect(_on_died.bind(i))
		else:
			_places[i].rest(strength)
		_places[i].marches = i < marchers
		@warning_ignore("integer_division")
		_places[i].march_delay = i / config.group_size * config.group_gap


func _spawn(at: Vector3, strength: float) -> Monster:
	var monster: Monster = config.monster.scene.instantiate()
	monster.config = config.monster
	monster.strength = strength
	monster.clock = clock
	monster.villa = villa
	monster.house = house
	monster.player = player
	monster.position = to_local(at)
	monster.rotation.y = randf() * TAU
	monster.alarmed.connect(_on_alarmed)
	add_child(monster)
	return monster


func _on_died(place: int) -> void:
	_places[place] = null
	monster_died.emit()


func _on_alarmed(source: Monster) -> void:
	for monster in living():
		if monster.global_position.distance_to(source.global_position) <= config.monster.alert_radius:
			monster.alert()
