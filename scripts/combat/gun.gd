class_name Gun
extends Node
## Trigger, magazine and shot of the gun Alex holds. It knows nothing about
## how the shot looks: the view model, effects and HUD listen to its signals.

signal fired(end: Vector3, normal: Vector3, hit_something: bool)
## Once per pull of the trigger, whatever the number of pellets.
signal shot_done(hit_a_body: bool)
## Lightning jumped from one to the next.
signal arced(from: Vector3, to: Vector3)
signal blasted(at: Vector3, radius: float)
signal hit_landed(hit: Hit)
signal kill_landed(hit: Hit)
signal ammo_changed(ammo: int)
signal reload_started
## No crystals left in the gun or the bag.
signal ran_dry
signal switched(config: GunConfig)

const SHOT_MASK := 1 | 4 # world, hurtbox
# A click waits this long for Alex to turn or raise the gun.
const CLICK_MEMORY := 0.3
const MONSTER_MASK := 8
const PLAYER_MASK := 2
# Damage at the edge of a blast, compared with its middle.
const BLAST_EDGE := 0.3
const SWITCH_TIME := 0.35
# Clicks of an empty gun are not heard more often than this.
const DRY_PAUSE := 0.4

@export var config: GunConfig

var ammo := 0

# Gun id -> what is loaded in the guns he has put away.
var _loaded: Dictionary[StringName, int] = {}
var _cooldown := 0.0
var _reload_left := 0.0
var _click_left := 0.0
var _was_pressed := false

@onready var _player: Player = owner


func _ready() -> void:
	ammo = config.magazine_size


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_click_left = maxf(_click_left - delta, 0.0)
	if _player.input.fire and not _was_pressed:
		_click_left = CLICK_MEMORY
	_was_pressed = _player.input.fire
	if is_reloading():
		_click_left = 0.0
		_reload_left -= delta
		if _reload_left <= 0.0:
			_finish_reload()
		return

	var next := _player.input.take_gun_choice()
	if next != 0:
		_choose(next)
	elif _player.input.take_reload() and ammo < magazine_size():
		_start_reload()
	elif wants_to_fire() and _player.is_ready_to_fire() and is_zero_approx(_cooldown):
		if ammo > 0:
			_fire()
		else:
			_start_reload()


## The trigger is held, or was clicked a moment ago and has not fired yet.
func wants_to_fire() -> bool:
	return not is_reloading() and (_player.input.fire or _click_left > 0.0)


func is_reloading() -> bool:
	return _reload_left > 0.0


## 0 at the start of a reload, 1 at the end.
func reload_progress() -> float:
	return 1.0 - _reload_left / config.reload_time


func magazine_size() -> int:
	return roundi(config.magazine_size * (1.0 + config.magazine_per_upgrade * _player.bag.upgrades_of(config)))


## Damage of a plain hit, with everything that makes Alex stronger.
func body_damage() -> float:
	return config.damage * _player.damage_scale() * (1.0 + config.damage_per_upgrade * _player.bag.upgrades_of(config))


## Takes another gun in his hands, loaded as he left it.
func equip(next: GunConfig) -> void:
	if next == config:
		return
	_loaded[config.id] = ammo
	config = next
	ammo = _loaded.get(config.id, 0)
	_reload_left = 0.0
	_cooldown = SWITCH_TIME
	switched.emit(config)
	ammo_changed.emit(ammo)


## A gun he just got is loaded.
func load_new(gun: GunConfig) -> void:
	if gun != config:
		_loaded[gun.id] = gun.magazine_size


func loaded_to_save() -> Dictionary:
	var all := _loaded.duplicate()
	all[config.id] = ammo
	return all


func loaded_from_save(all: Dictionary, held: StringName) -> void:
	_loaded.clear()
	for id: String in all:
		_loaded[StringName(id)] = int(all[id])
	for gun in _player.bag.all_guns:
		if gun.id == held and gun != config:
			config = gun
			switched.emit(config)
	ammo = _loaded.get(config.id, 0)
	_reload_left = 0.0
	ammo_changed.emit(ammo)


## choice: 1 the first gun he owns, 2 the second... or -1 / -2 for the one
## before or after this.
func _choose(choice: int) -> void:
	var guns := _player.bag.owned_guns()
	var index := choice - 1
	if choice < 0:
		index = posmod(guns.find(config) + (1 if choice == -2 else -1), guns.size())
	if index < guns.size():
		equip(guns[index])


func _start_reload() -> void:
	if _player.bag.crystals < config.crystals_per_shot:
		if is_zero_approx(_cooldown):
			_cooldown = DRY_PAUSE
			_click_left = 0.0
			ran_dry.emit()
		return
	_reload_left = config.reload_time
	reload_started.emit()


func _finish_reload() -> void:
	_reload_left = 0.0
	@warning_ignore("integer_division")
	var shots := mini(magazine_size() - ammo, _player.bag.crystals * config.shots_per_crystal / config.crystals_per_shot)
	_player.bag.take_crystals(ceili(float(shots * config.crystals_per_shot) / config.shots_per_crystal))
	ammo += shots
	ammo_changed.emit(ammo)


func _fire() -> void:
	ammo -= 1
	_click_left = 0.0
	_cooldown = 1.0 / config.shots_per_second
	ammo_changed.emit(ammo)

	var direction := _player.shot_direction()
	var hit_a_body := false
	for i in config.pellets:
		hit_a_body = _fly(_scatter(direction)) or hit_a_body
	shot_done.emit(hit_a_body)


func _scatter(direction: Vector3) -> Vector3:
	if config.pellet_spread <= 0.0:
		return direction
	var side := direction.cross(Vector3.UP).normalized()
	var way := direction.rotated(side, deg_to_rad(config.pellet_spread) * sqrt(randf()))
	return way.rotated(direction, randf() * TAU)


## One pellet. True when it hit something alive.
func _fly(direction: Vector3) -> bool:
	var eye := _player.eye_position()
	var end := eye + direction * config.max_range
	var query := PhysicsRayQueryParameters3D.create(eye, end, SHOT_MASK)
	query.collide_with_areas = true
	var result := _player.get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		fired.emit(end, Vector3.UP, false)
		return false
	fired.emit(result.position, result.normal, true)
	var hurtbox := result.collider as Hurtbox
	var hit_a_body := hurtbox != null and not hurtbox.health.is_dead()
	if hit_a_body:
		_hit(hurtbox, result.position, direction)
		if config.chain_targets > 0:
			_jump_on(hurtbox.health.get_parent(), result.position)
	if config.blast_radius > 0.0:
		hit_a_body = _explode(result.position + result.normal * 0.2) or hit_a_body
	return hit_a_body


## Lightning goes from one monster to the closest that it has not hit yet.
func _jump_on(first: Node, at: Vector3) -> void:
	var done: Array[Node] = [first]
	for i in config.chain_targets:
		var next: Node3D = null
		for body in _bodies_near(at, config.chain_range, MONSTER_MASK):
			if not body in done and (next == null or at.distance_squared_to(body.global_position) < at.distance_squared_to(next.global_position)):
				next = body
		if next == null:
			return
		var chest := next.global_position + Vector3.UP * 1.1
		arced.emit(at, chest)
		_strike_body(next, body_damage() * config.chain_share, (chest - at).normalized(), 0.0, chest)
		done.append(next)
		at = chest


## True when it hurt anybody but Alex.
func _explode(at: Vector3) -> bool:
	blasted.emit(at, config.blast_radius)
	var hurt := false
	var power := config.blast_damage * body_damage() / config.damage
	for body in _bodies_near(at, config.blast_radius, MONSTER_MASK | PLAYER_MASK):
		var chest := body.global_position + Vector3.UP * 0.9
		var share := lerpf(1.0, BLAST_EDGE, clampf(at.distance_to(chest) / config.blast_radius, 0.0, 1.0))
		var way := (chest - at).normalized()
		if body == _player:
			_strike_body(body, config.blast_damage * share * config.blast_own_share, way, config.blast_push, chest)
		else:
			_strike_body(body, power * share, way, config.blast_push * share, chest)
			hurt = true
	return hurt


## Everybody alive there who can be hurt.
func _bodies_near(at: Vector3, radius: float, mask: int) -> Array[Node3D]:
	var ball := SphereShape3D.new()
	ball.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.collision_mask = mask
	query.transform = Transform3D(Basis.IDENTITY, at)
	var found: Array[Node3D] = []
	for result in _player.get_world_3d().direct_space_state.intersect_shape(query, 32):
		var body: Node3D = result.collider
		if body.has_method("take_hit") and not (body.get("health") as Health).is_dead():
			found.append(body)
	return found


## Damage that does not come from a pellet: lightning and blasts.
func _strike_body(body: Node3D, damage: float, way: Vector3, push: float, at: Vector3) -> void:
	var health: Health = body.get("health")
	var hit := Hit.new()
	hit.damage = damage * _undead_scale(health)
	hit.position = at
	hit.direction = way
	hit.push = push
	hit.victim = body
	if body != _player:
		if not health.died.is_connected(_on_kill):
			health.died.connect(_on_kill, CONNECT_ONE_SHOT)
	body.call("take_hit", hit)
	if body != _player:
		hit_landed.emit(hit)


func _undead_scale(health: Health) -> float:
	var kind := health.get_parent().get("config") as MonsterConfig
	return config.undead_multiplier if kind != null and kind.is_undead else 1.0


func _hit(hurtbox: Hurtbox, position: Vector3, direction: Vector3) -> void:
	var hit := Hit.new()
	hit.headshot = hurtbox.is_head
	hit.stealth = hurtbox.health.unaware
	hit.critical = hit.headshot and randf() < config.critical_chance
	hit.weak = hurtbox.multiplier > 1.0
	hit.armoured = hurtbox.multiplier < 1.0
	hit.damage = body_damage() * _undead_scale(hurtbox.health) * hurtbox.multiplier * (config.headshot_multiplier if hit.headshot else 1.0) \
			* (config.critical_multiplier if hit.critical else 1.0) \
			* (config.stealth_multiplier if hit.stealth else 1.0)
	hit.position = position
	hit.direction = direction
	hit.victim = hurtbox.health.get_parent() as Node3D
	hit.burn_damage_per_second = config.burn_damage_per_second
	hit.burn_duration = config.burn_duration
	hit.slow_scale = config.slow_scale
	hit.slow_seconds = config.slow_seconds
	# Listening to the death also counts a kill made by the burn afterwards.
	var health := hurtbox.health
	if not health.died.is_connected(_on_kill):
		health.died.connect(_on_kill, CONNECT_ONE_SHOT)
	health.apply_hit(hit)
	hit_landed.emit(hit)


func _on_kill(hit: Hit) -> void:
	kill_landed.emit(hit)
