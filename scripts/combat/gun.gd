class_name Gun
extends Node
## Trigger, magazine and shot of the gun Alex holds. It knows nothing about
## how the shot looks: the view model, effects and HUD listen to its signals.

signal fired(end: Vector3, normal: Vector3, hit_something: bool)
signal hit_landed(hit: Hit)
signal kill_landed(hit: Hit)
signal ammo_changed(ammo: int)
signal reload_started

const SHOT_MASK := 1 | 4 # world, hurtbox
# A click waits this long for Alex to turn or raise the gun.
const CLICK_MEMORY := 0.3

@export var config: GunConfig

var ammo := 0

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
			_reload_left = 0.0
			ammo = config.magazine_size
			ammo_changed.emit(ammo)
		return

	if _player.input.take_reload() and ammo < config.magazine_size:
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


func _start_reload() -> void:
	_reload_left = config.reload_time
	reload_started.emit()


func _fire() -> void:
	ammo -= 1
	_click_left = 0.0
	_cooldown = 1.0 / config.shots_per_second
	ammo_changed.emit(ammo)

	var eye := _player.eye_position()
	var direction := _player.shot_direction()
	var end := eye + direction * config.max_range
	var query := PhysicsRayQueryParameters3D.create(eye, end, SHOT_MASK)
	query.collide_with_areas = true
	var result := _player.get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		fired.emit(end, Vector3.UP, false)
		return
	fired.emit(result.position, result.normal, true)
	var hurtbox := result.collider as Hurtbox
	if hurtbox != null and not hurtbox.health.is_dead():
		_hit(hurtbox, result.position, direction)


func _hit(hurtbox: Hurtbox, position: Vector3, direction: Vector3) -> void:
	var hit := Hit.new()
	hit.headshot = hurtbox.is_head
	hit.stealth = hurtbox.health.unaware
	hit.damage = config.damage * (config.headshot_multiplier if hit.headshot else 1.0) \
			* (config.stealth_multiplier if hit.stealth else 1.0)
	hit.position = position
	hit.direction = direction
	hit.burn_damage_per_second = config.burn_damage_per_second
	hit.burn_duration = config.burn_duration
	hit_landed.emit(hit)
	# Listening to the death also counts a kill made by the burn afterwards.
	var health := hurtbox.health
	if not health.died.is_connected(_on_kill):
		health.died.connect(_on_kill, CONNECT_ONE_SHOT)
	health.apply_hit(hit)


func _on_kill(hit: Hit) -> void:
	kill_landed.emit(hit)
