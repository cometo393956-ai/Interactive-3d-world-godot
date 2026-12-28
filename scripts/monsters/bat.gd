class_name Bat
extends Monster
## A monster that flies. It circles over its prey and dives at it: Alex when
## no roof is over him, on the balcony and up in the trees too, or else the
## windows and roof of the house. The Giant Bat is a very large one that
## shows its glowing chest while it dives.

# Metres it circles around its prey and above it, for a wingspan of 2 m.
const RING := Vector2(5.0, 4.5)
const HOUSE_RING := 13.0
const YARD := Vector3(0.0, 0.0, 9.0)
const YARD_RING := 8.0
const LOWEST := 1.0
const FALL_GRAVITY := 16.0
# A dive ends when it takes this long.
const LONGEST_DIVE := 3.5
const CHEST := 1.2

## Compared with a normal bat.
@export var span := 1.0

var _angle := 0.0
var _turn_way := 1.0
var _wait := 2.0
var _near_time := 0.0
var _aim := Vector3.ZERO
var _spun_down := false


func _ready() -> void:
	super()
	_angle = randf() * TAU
	_turn_way = [-1.0, 1.0].pick_random()


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		_drop(delta)
		return
	_timer += delta
	_night_time = _night_time + delta if clock.is_night() else 0.0
	_stagger = maxf(_stagger - delta, 0.0)
	_slow_left -= delta
	_look_left -= delta
	if _look_left <= 0.0:
		_look_left = LOOK_INTERVAL
		_sees_player = _look()
	match state:
		State.WANDER:
			if not _night_calls():
				_circle(villa.to_global(YARD) + Vector3.UP * config.fly_height * 0.8, YARD_RING, config.wander_speed, delta)
		State.ALERT:
			_hover(player.global_position, delta)
			if _timer >= config.alert_time:
				_enter(State.CHASE)
		State.CHASE: _chase(delta)
		State.MARCH: _fly_to_house(delta)
		State.ATTACK: _dive(delta)
		State.RETURN: _fly_home(delta)
		_: _enter(State.RETURN)


## True while its chest can be seen: from the moment it draws back.
func is_diving() -> bool:
	return state == State.ATTACK


func starting_place(on_ground: Vector3) -> Vector3:
	return on_ground + Vector3.UP * config.fly_height


func alert() -> void:
	if state == State.DEAD or is_hunting():
		_lost = 0.0
	elif clock.is_night() and _is_covered():
		marches = true
		if state != State.ATTACK:
			_enter(State.MARCH)
	else:
		_enter(State.ALERT)


func _enter(next: State) -> void:
	super(next)
	_wait = randf_range(config.circle_time.x, config.circle_time.y)
	_near_time = 0.0
	(_body as BatBody).show_chest(state == State.ATTACK)


## A roof keeps it away from him.
func _is_covered() -> bool:
	return house.is_under_roof(player.global_position)


func _look() -> bool:
	if player.is_dead() or _is_covered():
		return false
	var sight := config.lose_range
	if state != State.CHASE and state != State.ALERT:
		sight = config.sight_range * (config.crouch_sight_scale if player.is_crouching else 1.0)
	var at := player.eye_position()
	if global_position.distance_to(at) > sight:
		return false
	var query := PhysicsRayQueryParameters3D.create(global_position, at, WORLD_MASK)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _chase(delta: float) -> void:
	var prey := player.global_position
	var night := clock.is_night()
	var has_prey := _sees_player if night else villa.contains(prey)
	_lost = 0.0 if has_prey else _lost + delta
	if night and _is_covered():
		marches = true
		_enter(State.MARCH)
	elif _lost >= config.give_up_time:
		_enter(State.MARCH if night and marches else State.RETURN)
	else:
		_circle(prey + Vector3.UP * RING.y * sqrt(span), RING.x * span, config.chase_speed, delta)
		if has_prey and _timer >= _wait:
			_prey = Prey.ALEX
			_start_swing()


func _fly_to_house(delta: float) -> void:
	if not clock.is_night():
		_enter(State.RETURN)
		return
	if _sees_player:
		_enter(State.ALERT)
		return
	if march_via != Vector3.INF:
		_steer(march_via + Vector3.UP * config.fly_height, config.march_speed, delta)
		if _arrived(march_via, VIA_ARRIVE):
			march_via = Vector3.INF
		return
	var over := house.global_position + Vector3.UP * config.fly_height
	if _flat(over - global_position).length() > HOUSE_RING + 4.0:
		_steer(over, config.march_speed, delta)
		return
	_circle(over, HOUSE_RING, config.chase_speed, delta)
	_near_time += delta
	if _near_time >= _wait:
		_claim_spot()
		_prey = Prey.HOUSE
		_start_swing()


func _claim_spot(_blocked: Marker3D = null) -> void:
	_spot = house.bat_spot(global_position, config.is_boss)


func _start_swing() -> void:
	super()
	_aim = _target()


func _target() -> Vector3:
	if _prey == Prey.HOUSE:
		return _spot.global_position
	return player.global_position + Vector3.UP * CHEST * (0.5 if player.is_crouching else 1.0)


## It draws back, dives in a straight line, strikes and climbs away. Alex
## can get out of the way: it only follows him for the first half.
func _dive(delta: float) -> void:
	if _timer < config.windup_time:
		_aim = _target()
		_hover(_aim, delta)
		(_body as BatBody).draw_back(_timer / config.windup_time)
		return
	var time := _timer - config.windup_time
	var gap := _aim - global_position
	if _prey == Prey.ALEX and not _is_covered() and gap.length() > config.dive_speed * 0.45:
		_aim = _aim.lerp(_target(), 1.0 - exp(-5.0 * delta))
	velocity = velocity.move_toward(gap.normalized() * config.dive_speed * speed_scale(), config.acceleration * 5.0 * delta)
	_fly(delta)
	if _has_struck:
		return
	var is_there := gap.length() < maxf(config.attack_range * 0.5, 0.7)
	var has_him := _prey == Prey.ALEX and global_position.distance_to(_target()) <= config.attack_range
	if is_there or has_him or time > LONGEST_DIVE or (time > 0.4 and get_slide_collision_count() > 0):
		_strike_at_end(has_him)


func _strike_at_end(has_him: bool) -> void:
	_has_struck = true
	_body.swing(0.0, 0.0, 1.0)
	var close := global_position.distance_to(_aim) < config.attack_range + STRIKE_MARGIN + 1.0
	if has_him or (_prey == Prey.ALEX and global_position.distance_to(_target()) <= config.attack_range + STRIKE_MARGIN):
		_strike_player()
	elif _prey == Prey.HOUSE and close:
		house.strike(config.house_damage * strength, _spot.global_position)
		_body.burst_dust(_spot.global_position)
	velocity = Vector3.UP * config.chase_speed + _flat(velocity) * 0.4
	if not clock.is_night() and not villa.contains(player.global_position):
		_enter(State.RETURN)
	else:
		_enter(State.CHASE if _prey == Prey.ALEX else State.MARCH)


func _fly_home(delta: float) -> void:
	if not _leaves and _night_calls():
		return
	_steer(_home, config.march_speed, delta)
	if global_position.distance_to(_home) < 3.0:
		if _leaves:
			queue_free()
		else:
			_enter(State.WANDER)


func _circle(middle: Vector3, ring: float, speed: float, delta: float) -> void:
	var out := _flat(global_position - middle)
	if out.length() < ring * 1.6:
		_angle = atan2(out.z, out.x) + _turn_way * 0.7
	var bob := sin(_night_time * 1.7 + _angle) * 0.6
	_steer(middle + Vector3(cos(_angle) * ring, bob, sin(_angle) * ring), speed, delta)
	if get_slide_collision_count() > 0:
		_turn_way = -_turn_way
		_angle += _turn_way


func _hover(watched: Vector3, delta: float) -> void:
	velocity = velocity.move_toward(Vector3.UP * 0.6, config.acceleration * delta)
	_fly(delta)
	_turn_to(watched - global_position, delta)


func _steer(to: Vector3, speed: float, delta: float) -> void:
	var wish := (to - global_position).limit_length(1.0) * speed * speed_scale()
	if _stagger > 0.0:
		wish *= 0.2
	velocity = velocity.move_toward(wish, config.acceleration * delta)
	_fly(delta)


func _fly(delta: float) -> void:
	var lowest := villa.ground.height_at(global_position.x, global_position.z) + LOWEST * span
	if global_position.y < lowest:
		velocity.y = maxf(velocity.y, 2.0)
	move_and_slide()
	_turn_to(velocity, delta)
	_body.walk(velocity.length(), delta)
	(_body as BatBody).lean(velocity, delta)


func _turn_to(way: Vector3, delta: float) -> void:
	if _flat(way).length() > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-config.turn_speed * delta))


func _on_died(hit: Hit) -> void:
	velocity = velocity * 0.4 + hit.direction * 2.0 if hit != null else velocity * 0.4
	super(hit)


## Dead: it falls out of the air and lies in the snow.
func _drop(delta: float) -> void:
	if _spun_down:
		return
	velocity.y -= FALL_GRAVITY * delta
	var from := global_position
	var to := from + velocity * delta
	var query := PhysicsRayQueryParameters3D.create(from, to + Vector3.DOWN * 0.25 * span, WORLD_MASK)
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(query)
	if floor_hit.is_empty():
		global_position = to
		return
	_spun_down = true
	global_position = floor_hit.position + Vector3.UP * 0.15 * span
	(_body as BatBody).lie_still()
