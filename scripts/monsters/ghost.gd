class_name Ghost
extends Monster
## It floats through trees and rocks, keeps its distance and throws violet
## wisps: at Alex when it sees him, or else at the windows of the house.

const FLOAT_HEIGHT := 0.55
const BOB := 0.18
const HAND := Vector3(0.0, 1.35, -0.6)
const CIRCLE := 9.0
# It never comes closer to the middle of the house than this.
const HOUSE_GAP := 9.5
const LEAVE_HOUSE := 3.0

@export var wisp_scene: PackedScene

var _life := 0.0
var _side := 1.0
var _shot_wait := 0.0
var _has_shot := true


func _ready() -> void:
	super()
	_life = randf() * 20.0
	_side = [-1.0, 1.0].pick_random()
	_shot_wait = randf_range(0.5, 1.0) * config.shot_pause


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_timer += delta
	_life += delta
	_night_time = _night_time + delta if clock.is_night() else 0.0
	_stagger = maxf(_stagger - delta, 0.0)
	_slow_left -= delta
	_look_left -= delta
	_shot_wait -= delta
	if _look_left <= 0.0:
		_look_left = LOOK_INTERVAL
		_sees_player = _look()
	match state:
		State.WANDER:
			if not _night_calls():
				var way := _life * 0.13 * _side
				_float_to(villa.global_position + Vector3(cos(way), 0.0, sin(way)) * CIRCLE, config.wander_speed, delta)
		State.ALERT:
			_float_to(global_position, 0.0, delta)
			_turn_to(player.global_position, delta)
			if _timer >= config.alert_time:
				_enter(State.CHASE)
		State.CHASE: _haunt(delta)
		State.MARCH: _haunt_house(delta)
		State.ATTACK: _throw(delta)
		State.RETURN:
			if _leaves or not _night_calls():
				_float_to(_home, config.march_speed, delta)
				if _arrived(_home) and _leaves:
					queue_free()
				elif _arrived(_home):
					_enter(State.WANDER)
		_: _enter(State.RETURN)


func alert() -> void:
	if state == State.DEAD or is_hunting():
		_lost = 0.0
	elif clock.is_night() and house.shelters(player.global_position, global_position):
		marches = true
		if state != State.ATTACK:
			_enter(State.MARCH)
	else:
		_enter(State.ALERT)


## Keeps its distance from Alex and drifts round him.
func _haunt(delta: float) -> void:
	var night := clock.is_night()
	var prey := player.global_position
	var has_prey := _sees_player if night else villa.contains(prey)
	_lost = 0.0 if has_prey else _lost + delta
	if night and house.shelters(prey, global_position):
		marches = true
		_enter(State.MARCH)
		return
	if _lost >= config.give_up_time:
		_enter(State.MARCH if night and marches else State.RETURN)
		return
	var out := _flat(global_position - prey)
	var around := out.normalized().rotated(Vector3.UP, 0.35 * _side) * config.keep_distance
	_float_to(prey + around, config.chase_speed, delta)
	_turn_to(prey, delta)
	if _sees_player and _shot_wait <= 0.0 and out.length() < config.shot_range:
		_begin_throw(Prey.ALEX)


func _haunt_house(delta: float) -> void:
	if not clock.is_night():
		_enter(State.RETURN)
		return
	if _sees_player:
		_enter(State.ALERT)
		return
	if march_via != Vector3.INF:
		_float_to(march_via, config.march_speed, delta)
		if _arrived(march_via, VIA_ARRIVE):
			march_via = Vector3.INF
		return
	var out := _flat(global_position - house.global_position)
	if out.length() > config.keep_distance + 5.0:
		_float_to(house.global_position, config.march_speed, delta)
		return
	_float_to(house.global_position + out.normalized().rotated(Vector3.UP, 0.3 * _side) * (config.keep_distance + 2.0), config.wander_speed, delta)
	_turn_to(house.global_position, delta)
	if _shot_wait <= 0.0:
		_begin_throw(Prey.HOUSE)


func _claim_spot(_blocked: Marker3D = null) -> void:
	_spot = house.bat_spot(global_position, false)


func _begin_throw(prey: Prey) -> void:
	_prey = prey
	if prey == Prey.HOUSE:
		_claim_spot()
	_shot_wait = config.shot_pause * randf_range(0.85, 1.2)
	_start_swing()


func _throw(delta: float) -> void:
	var at := _spot.global_position if _prey == Prey.HOUSE else player.eye_position() + Vector3.DOWN * 0.45
	_float_to(global_position, 0.0, delta)
	_turn_to(at, delta)
	_body.swing(_timer, config.windup_time, config.windup_time + config.recover_time)
	if not _has_struck and _timer >= config.windup_time:
		_has_struck = true
		var wisp: Missile = wisp_scene.instantiate()
		get_parent().add_child(wisp)
		wisp.launch(self, to_global(HAND), at, _spot if _prey == Prey.HOUSE else null)
	if _timer >= config.windup_time + config.recover_time:
		_enter(State.CHASE if _prey == Prey.ALEX else State.MARCH)


func _float_to(to: Vector3, speed: float, delta: float) -> void:
	var way := _flat(to - global_position)
	var wish := way.limit_length(1.0) * speed * speed_scale() * (0.2 if _stagger > 0.0 else 1.0)
	velocity = _flat(velocity).move_toward(wish, config.acceleration * delta)
	var next := global_position + velocity * delta
	var from_house := _flat(next - house.global_position)
	if from_house.length() < HOUSE_GAP:
		next += from_house.normalized() * LEAVE_HOUSE * delta
	next.y = lerpf(next.y, villa.ground.height_at(next.x, next.z) + FLOAT_HEIGHT + sin(_life * 1.6) * BOB, 1.0 - exp(-4.0 * delta))
	global_position = next
	if velocity.length() > 0.4:
		_turn_to(global_position + velocity, delta)
	_body.walk(velocity.length(), delta)


func _turn_to(at: Vector3, delta: float) -> void:
	var way := at - global_position
	if _flat(way).length() > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-config.turn_speed * delta))


func _on_safe_velocity(_safe: Vector3) -> void:
	pass
