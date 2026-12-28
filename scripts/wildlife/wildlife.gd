class_name Wildlife
extends Node3D
## Lets animals live in the valley by day and brings new ones every morning.
## At nightfall those that Alex cannot see hide until the next day.

signal hunted(kind: AnimalConfig)
signal taken(kind: AnimalConfig)

const TRIES := 40
const SEEN_RANGE := 45.0

@export var config: WildlifeConfig
@export var clock: GameClock
@export var ground: TestGround
@export var player: Player
@export var nav_ground: NavGround


func _ready() -> void:
	clock.phase_changed.connect(_on_phase_changed)
	player.gun.shot_done.connect(func(_hit: bool) -> void: _scare_all(player.global_position))
	if not nav_ground.is_walkable:
		await nav_ground.walkable
	if not clock.is_night():
		_fill()


func living(id := &"") -> Array[Animal]:
	var all: Array[Animal] = []
	for child in get_children():
		var animal := child as Animal
		if animal != null and not animal.is_dead() and not animal.is_queued_for_deletion() and (id == &"" or animal.config.id == id):
			all.append(animal)
	return all


func spawn(kind: AnimalConfig, spot: Vector2) -> Animal:
	var animal: Animal = kind.scene.instantiate()
	animal.config = kind
	animal.player = player
	animal.ground = ground
	animal.active_range = config.active_range
	animal.position = Vector3(spot.x, ground.height_at(spot.x, spot.y) + 0.1, spot.y)
	animal.died.connect(_on_died)
	animal.taken.connect(func(it: Animal) -> void: taken.emit(it.config))
	add_child(animal)
	return animal


## Brings every kind back to its full number.
func _fill() -> void:
	for kind in config.kinds:
		var wanted := kind.groups * roundi((kind.group_size.x + kind.group_size.y) * 0.5)
		var missing := wanted - living(kind.id).size()
		while missing > 0:
			var middle := _free_spot()
			for i in mini(randi_range(kind.group_size.x, kind.group_size.y), missing):
				spawn(kind, middle + Vector2.from_angle(randf() * TAU) * kind.group_spread * sqrt(randf()))
				missing -= 1


func _free_spot() -> Vector2:
	var limit := minf(ground.config.size * 0.5 - 14.0, config.land_radius)
	var best := Vector2(limit, 0.0)
	for i in TRIES:
		var spot := Vector2(randf_range(-limit, limit), randf_range(-limit, limit))
		if spot.length() < config.house_distance or spot.distance_to(ground.config.villa_position) < config.villa_distance \
				or ground.is_taken(spot) or ground.is_on_flat(spot):
			continue
		best = spot
		if spot.distance_to(Vector2(player.global_position.x, player.global_position.z)) > config.player_distance:
			break
	return best


func _on_phase_changed(phase: GameClock.Phase) -> void:
	if phase == GameClock.Phase.DAY:
		_fill()
	elif phase == GameClock.Phase.NIGHT:
		for animal in living():
			if animal.global_position.distance_to(player.global_position) > SEEN_RANGE:
				animal.queue_free()


func _scare_all(from: Vector3) -> void:
	for animal in living():
		animal.hear_shot(from)


func _on_died(animal: Animal, by_alex: bool) -> void:
	if by_alex:
		hunted.emit(animal.config)
	if not animal.was_eaten:
		get_tree().create_timer(config.corpse_time, false, true).timeout.connect(func() -> void:
			if is_instance_valid(animal):
				animal.queue_free())
