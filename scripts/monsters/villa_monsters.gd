class_name VillaMonsters
extends Node3D
## Fills the villa grounds every morning and passes the alarm between
## monsters. A monster killed by day is missing from that night's attack.

@export var config: VillaConfig
@export var clock: GameClock
@export var villa: Villa
@export var house: House
@export var player: Player
@export var nav_ground: NavGround

## One place per monster; null while it is dead.
var _places: Array[Monster] = []


func _ready() -> void:
	_places.resize(config.monster_count)
	if not nav_ground.is_walkable:
		await nav_ground.walkable
	_refill()
	clock.phase_changed.connect(_on_phase_changed)


func living() -> Array[Monster]:
	return _places.filter(func(monster: Monster) -> bool: return monster != null)


func _on_phase_changed(phase: GameClock.Phase) -> void:
	if phase == GameClock.Phase.DAY:
		_refill()


func _refill() -> void:
	for i in _places.size():
		if _places[i] == null:
			_places[i] = _spawn(villa.random_spot(player.global_position, config.spawn_distance))
			_places[i].died.connect(func() -> void: _places[i] = null)
		_places[i].marches = i < config.marcher_count


func _spawn(at: Vector3) -> Monster:
	var monster: Monster = config.monster.scene.instantiate()
	monster.config = config.monster
	monster.clock = clock
	monster.villa = villa
	monster.house = house
	monster.player = player
	monster.position = to_local(at)
	monster.rotation.y = randf() * TAU
	monster.alarmed.connect(_on_alarmed)
	add_child(monster)
	return monster


func _on_alarmed(source: Monster) -> void:
	for monster in living():
		if monster.global_position.distance_to(source.global_position) <= config.monster.alert_radius:
			monster.alert()
