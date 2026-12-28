class_name Monster
extends CharacterBody3D
## A villa monster's mind and movement. By day it wanders the grounds and
## fights only when shot, and never leaves them. By night it attacks Alex on
## sight, anywhere, and marchers go and beat on the house. Once its door is
## open or broken they come in after him. If he sits in a tree, they gather
## round it and beat on the trunk.

signal alarmed(monster: Monster)
signal died
signal state_changed(state: State)

enum State { WANDER, ALERT, CHASE, ATTACK, RETURN, MARCH, TREE, DEAD }
enum Prey { ALEX, HOUSE, TREE }

const WORLD_MASK := 1
const GRAVITY := 20.0
const EYE_HEIGHT := 1.5
const LOOK_INTERVAL := 0.2
# The land has many small pieces to walk on; with fewer than this a monster
# far away finds no way to the house.
const PATH_REACH := 20000
# Seconds without getting anywhere before it is helped, and how far.
const HELD_TIME := 2.0
const FREE_STEP := 0.7
const CORNER_NEAR := 0.6
const CORNER_HEIGHT := 0.4
const CORNER_HEIGHT_MOST := 2.0
const REPATH_INTERVAL := 0.3
const ARRIVE := 0.9
const ARRIVE_AT_WALL := 0.45
# A blow still lands this much beyond the range that started it.
const STRIKE_MARGIN := 0.4
const REACH_HEIGHT := 1.8
const STEP_HEIGHT := 0.45
const STEP_AHEAD := 0.2
# Blocked this long, it looks for another way.
const STUCK_TIME := 2.0
const STUCK_ARRIVE := 2.0
const VIA_ARRIVE := 5.0
const FALLING := -12.0
# Room for the faster nights in the agent's highest speed.
const TOP_HASTE := 1.4

var config: MonsterConfig
var clock: GameClock
var villa: Villa
var house: House
var player: Player
## Goes to the house at night instead of guarding the villa.
var marches := false
## Seconds after nightfall before it sets out, so groups follow each other.
var march_delay := 0.0
## It goes round by this place on its way to the house. INF goes straight.
var march_via := Vector3.INF
## Multiplies its damage. Later nights bring stronger monsters.
var strength := 1.0
## Speed and sight on this night, compared with a normal one.
var haste := 1.0
var sight_scale := 1.0
var state := State.WANDER

var _home := Vector3.ZERO
var _goal := Vector3.ZERO
var _speed := 0.0
# Where it turns while it stands still. Zero keeps the current facing.
var _face := Vector3.ZERO
var _spot: Marker3D
var _prey := Prey.ALEX
var _tree: ClimbTree
# Its place round that tree.
var _place := 0
var _has_struck := false
var _sees_player := false
var _timer := 0.0
var _lost := 0.0
var _look_left := 0.0
var _repath_left := 0.0
var _stagger := 0.0
var _stuck := 0.0
var _held := 0.0
var _night_time := 0.0
var _goes_straight := false
var _slow_left := 0.0
var _slow_scale := 1.0
var _leaves := false
var _voice: Voice

@onready var health: Health = $Health
@onready var _body: MonsterBody = $Body
@onready var _agent: NavigationAgent3D = $Agent


func _ready() -> void:
	_home = global_position
	health.setup(config.max_health)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	health.burning_changed.connect(_body.show_burning)
	_body.setup(config)
	_voice = Voice.new(config.voice_name(), config.is_boss)
	add_child(_voice)
	_voice.listen_to(health)
	_agent.max_speed = maxf(_agent.max_speed, config.chase_speed * config.dash_scale * TOP_HASTE)
	_agent.path_search_max_polygons = PATH_REACH
	_agent.velocity_computed.connect(_on_safe_velocity)
	_look_left = randf() * LOOK_INTERVAL
	_enter(State.WANDER)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_timer += delta
	_night_time = _night_time + delta if clock.is_night() else 0.0
	_stagger = maxf(_stagger - delta, 0.0)
	_slow_left -= delta
	_repath_left -= delta
	_look_left -= delta
	if _look_left <= 0.0:
		_look_left = LOOK_INTERVAL
		_sees_player = _look()

	_speed = 0.0
	_face = Vector3.ZERO
	match state:
		State.WANDER: _wander()
		State.ALERT: _stare()
		State.CHASE: _chase(delta)
		State.ATTACK: _attack()
		State.RETURN: _return_home()
		State.MARCH: _march()
		State.TREE: _besiege_tree()

	_speed *= speed_scale()
	var wish := Vector3.ZERO
	# The path ends a little early, so the last bit is walked straight.
	_goes_straight = _speed > 0.0 and _agent.is_navigation_finished()
	if _speed > 0.0 and _stagger <= 0.0:
		var next := _agent.target_position if _goes_straight else _next_step()
		wish = _flat(next - global_position).normalized() * _speed
	var is_blocked := wish != Vector3.ZERO and _flat(velocity).length() < _speed * 0.2
	_stuck = _stuck + delta if is_blocked else 0.0
	# The agent steers around other monsters and answers with a safe velocity.
	_agent.velocity = wish
	if _goes_straight:
		_move(wish)


## A new day: wounds are healed and it may have grown stronger.
func rest(new_strength: float) -> void:
	strength = new_strength
	health.setup(config.max_health)


## Where it appears for a place on the ground.
func starting_place(on_ground: Vector3) -> Vector3:
	return on_ground


## It goes home and is not seen again.
func leave_for_good() -> void:
	_leaves = true
	if state != State.DEAD:
		_enter(State.RETURN)


## Puts it somewhere else at once and sends it to the house.
func rush_from(spot: Vector3) -> void:
	march_delay = 0.0
	global_position = spot
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	_enter(State.MARCH)


## Something other than a shot hurt it.
func take_hit(hit: Hit) -> void:
	velocity += hit.direction * hit.push
	health.apply_hit(hit)


## A shot was fired at this monster or one close to it.
func alert() -> void:
	match state:
		State.DEAD, State.TREE:
			return
		State.ALERT, State.CHASE:
			_lost = 0.0
			return
		State.ATTACK when _prey != Prey.HOUSE:
			return
	if clock.is_night() and house.shelters(player.global_position, global_position):
		# It cannot get at him, so it takes it out on the house.
		marches = true
		if state == State.WANDER or state == State.RETURN:
			_enter(State.MARCH)
		return
	_enter(State.ALERT)


## Below 1 while something slows it down.
func speed_scale() -> float:
	return haste * (_slow_scale if _slow_left > 0.0 else 1.0)


func is_going_home() -> bool:
	return state == State.RETURN


func is_hunting() -> bool:
	return state in [State.ALERT, State.CHASE, State.TREE] or (state == State.ATTACK and _prey != Prey.HOUSE)


func is_attacking_house() -> bool:
	return state == State.ATTACK and _prey == Prey.HOUSE


func is_attacking_tree() -> bool:
	return state == State.ATTACK and _prey == Prey.TREE


func _exit_tree() -> void:
	house.release_spot(self)


func _enter(next: State) -> void:
	state = next
	_timer = 0.0
	_lost = 0.0
	_stuck = 0.0
	_repath_left = 0.0
	if state == State.MARCH:
		_claim_spot()
	elif not is_attacking_house():
		house.release_spot(self)
	if state == State.TREE:
		_place = _tree.claim_spot(self)
	elif _tree != null and not is_attacking_tree():
		_tree.release_spot(self)
		_tree = null
	if state == State.WANDER:
		_pick_walk()
	health.unaware = not is_hunting()
	_voice.show_mood(is_hunting())
	if state == State.ALERT:
		_voice.say(&"notice")
	elif state == State.ATTACK:
		_voice.say(&"attack")
	_body.show_mood(is_hunting())
	state_changed.emit(state)


func _wander() -> void:
	if _night_calls():
		return
	if not villa.contains(global_position):
		_enter(State.RETURN)
	elif _arrived(_goal) or _stuck > STUCK_TIME:
		_pick_walk()
	elif _timer > 0.0:
		_go(_goal, config.wander_speed)


## The next stroll starts after a rest: the timer counts up from below zero.
func _pick_walk() -> void:
	_goal = villa.random_spot()
	_timer = -randf_range(config.wander_pause.x, config.wander_pause.y)
	_stuck = 0.0


## At night a calm monster hunts or marches instead. True if it did.
func _night_calls() -> bool:
	if not clock.is_night():
		return false
	if _sees_player:
		_enter(State.ALERT)
	elif marches and _night_time >= march_delay:
		_enter(State.MARCH)
	return state == State.ALERT or state == State.MARCH


func _stare() -> void:
	_face = player.global_position - global_position
	if _timer >= config.alert_time:
		_enter(State.CHASE)


func _chase(delta: float) -> void:
	var prey := player.global_position
	_face = prey - global_position
	var night := clock.is_night()
	if night and house.shelters(prey, global_position):
		marches = true
		_enter(State.MARCH)
		return
	var has_prey := _sees_player if night else villa.contains(prey)
	_lost = 0.0 if has_prey else _lost + delta
	if _lost >= config.give_up_time:
		_enter(State.MARCH if night and marches else State.RETURN)
	elif not night and not has_prey:
		return # It stops at the gate and glares.
	elif _sees_player and player.climber.tree != null:
		_tree = player.climber.tree
		_enter(State.TREE)
	elif _can_reach(config.attack_range):
		_prey = Prey.ALEX
		_start_swing()
	else:
		_go(prey, config.chase_speed)


func _start_swing() -> void:
	_has_struck = false
	_enter(State.ATTACK)


func _attack() -> void:
	match _prey:
		Prey.HOUSE: _face = -_spot.global_basis.z
		Prey.TREE: _face = _tree.global_position - global_position
		_: _face = player.global_position - global_position
	var length := config.windup_time + config.recover_time
	_body.swing(_timer, config.windup_time, length)
	if not _has_struck and _timer >= config.windup_time:
		_has_struck = true
		if _prey == Prey.HOUSE:
			_strike_house()
		elif _prey == Prey.TREE:
			_strike_tree()
		elif _can_reach(config.attack_range + STRIKE_MARGIN):
			_strike_player()
	if _timer < length:
		return
	if _prey == Prey.TREE:
		_enter(State.TREE)
	elif _prey == Prey.ALEX:
		_enter(State.CHASE)
	elif not clock.is_night():
		_enter(State.RETURN)
	elif _sees_player:
		_enter(State.ALERT)
	elif house.is_spot_spent(_spot):
		_enter(State.MARCH)
	else:
		_start_swing()


func _strike_player() -> void:
	var hit := Hit.new()
	hit.damage = config.attack_damage * strength
	hit.position = player.eye_position()
	hit.direction = _flat(player.global_position - global_position).normalized()
	hit.push = config.attack_push
	player.take_hit(hit)


func _strike_house() -> void:
	var from := _spot.global_position + Vector3.UP * EYE_HEIGHT
	var query := PhysicsRayQueryParameters3D.create(from, from - _spot.global_basis.z * 2.5, WORLD_MASK)
	var wall := get_world_3d().direct_space_state.intersect_ray(query)
	if not wall.is_empty():
		house.strike(config.house_damage * strength, wall.position, wall.collider == house.door)
		_body.burst_dust(wall.position)


func _strike_tree() -> void:
	var out := _flat(global_position - _tree.global_position).normalized() * _tree.trunk_radius
	_body.burst_dust(_tree.global_position + out + Vector3.UP * EYE_HEIGHT)
	_tree.strike(global_position)


## Alex is up there. The first to come beat on the trunk, the others wait
## behind them for a place. They only give up at dawn.
func _besiege_tree() -> void:
	if not clock.is_night():
		_enter(State.RETURN)
		return
	if player.climber.tree != _tree:
		_enter(State.CHASE)
		return
	_face = _tree.global_position - global_position
	if (not _tree.is_front(_place) and _tree.has_free_front()) or _stuck > STUCK_TIME * 2.0:
		_place = _tree.claim_spot(self)
		_stuck = 0.0
	var at := _tree.spot_position(_place)
	if not _arrived(at, ARRIVE_AT_WALL):
		_go(at, config.chase_speed)
	elif _tree.is_front(_place):
		_prey = Prey.TREE
		_start_swing()


func _return_home() -> void:
	if not _leaves and _night_calls():
		return
	if _arrived(_home) and _leaves:
		queue_free()
	elif _arrived(_home):
		_enter(State.WANDER)
	else:
		_go(_home, config.march_speed)


func _march() -> void:
	if not clock.is_night():
		_enter(State.RETURN)
	elif _sees_player:
		_enter(State.ALERT)
	elif march_via != Vector3.INF:
		if _arrived(march_via, VIA_ARRIVE):
			march_via = Vector3.INF
			_claim_spot()
		else:
			_go(march_via, config.march_speed)
	elif _stuck > STUCK_TIME and not _arrived(_spot.global_position, ARRIVE_AT_WALL):
		# Others are in the way. It tries another place, unless there is an
		# open door to press through.
		_claim_spot(null if house.door.is_passable() else _spot)
		_stuck = 0.0
	elif house.is_spot_spent(_spot) and not house.is_inside(player.global_position):
		_claim_spot() # He is not in there, so it goes for a wall.
	elif _arrived(_spot.global_position, ARRIVE_AT_WALL):
		_prey = Prey.HOUSE
		_start_swing()
	else:
		_go(_spot.global_position, config.march_speed)


func _claim_spot(blocked: Marker3D = null) -> void:
	_spot = house.claim_spot(self, house.is_inside(player.global_position), blocked)


func _go(to: Vector3, speed: float) -> void:
	_speed = speed
	if _repath_left <= 0.0 and (not _agent.target_position.is_equal_approx(to) or _stuck > STUCK_TIME):
		_repath_left = REPATH_INTERVAL
		_agent.target_position = to


func _arrived(at: Vector3, near := ARRIVE) -> bool:
	var gap := _flat(at - global_position).length()
	return gap < near or (_stuck > STUCK_TIME and gap < STUCK_ARRIVE)


func _look() -> bool:
	var spot := player.global_position
	if player.is_dead() or house.shelters(spot, global_position):
		return false
	if house.is_inside(spot) and house.can_hear_inside(global_position):
		return true
	var sight := config.lose_range
	if state != State.CHASE and state != State.ALERT:
		sight = config.sight_range * (config.crouch_sight_scale if player.is_crouching else 1.0)
	if global_position.distance_to(spot) > sight * sight_scale:
		return false
	var tree := player.climber.tree
	return (tree != null and tree.is_besieged()) or _has_clear_line()


func _has_clear_line() -> bool:
	var from := global_position + Vector3.UP * EYE_HEIGHT
	var query := PhysicsRayQueryParameters3D.create(from, player.eye_position(), WORLD_MASK)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _can_reach(reach: float) -> bool:
	var gap := player.global_position - global_position
	return _flat(gap).length() <= reach and absf(gap.y) < REACH_HEIGHT \
			and not house.shelters(player.global_position, global_position) and _has_clear_line()


func _on_safe_velocity(safe: Vector3) -> void:
	if state != State.DEAD and not _goes_straight:
		_move(safe)


func _move(safe: Vector3) -> void:
	var delta := get_physics_process_delta_time()
	var flat := _flat(velocity).move_toward(_flat(safe), config.acceleration * delta)
	velocity = Vector3(flat.x, velocity.y - GRAVITY * delta, flat.z)
	move_and_slide()
	if velocity.y < FALLING:
		_stay_above_ground()
	if is_on_wall() and is_on_floor() and safe.length() > 0.1:
		_climb_step(safe.normalized() * STEP_AHEAD)
	_held = _held + delta if _stuck > 0.0 else 0.0
	if _held > HELD_TIME:
		_held = 0.0
		_free_itself()
	var heading := flat if _speed > 0.0 else _flat(_face)
	if heading.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-heading.x, -heading.z), 1.0 - exp(-config.turn_speed * delta))
	_body.walk(flat.length(), delta)


## Whatever pushed it through the snow, it comes out again.
func _stay_above_ground() -> void:
	var height := villa.ground.height_at(global_position.x, global_position.z)
	if global_position.y < height - 1.0:
		global_position.y = height + 0.2
		velocity.y = 0.0


## The next corner of its way. Between two corners the way is straight and the
## snow is not, so a corner can lie well under or over the monster's feet. The
## agent would wait there for ever, so it is told how far off the height is.
func _next_step() -> Vector3:
	_agent.path_height_offset = 0.0
	var next := _agent.get_next_path_position()
	var gap := next.y - global_position.y
	if absf(gap) > CORNER_HEIGHT and absf(gap) < CORNER_HEIGHT_MOST and _flat(next - global_position).length() < CORNER_NEAR:
		_agent.path_height_offset = gap
		next = _agent.get_next_path_position()
	return next


## A crease in the snow can hold a monster for good. It is set down a small
## step further along its way, if there is room.
func _free_itself() -> void:
	var ahead := global_position.move_toward(_agent.get_next_path_position(), FREE_STEP)
	var place := Transform3D(global_basis, ahead + Vector3.UP * STEP_HEIGHT)
	if not test_move(place, Vector3.UP * 0.02):
		global_transform = place


## Steps up a low ledge, such as the side of the porch.
func _climb_step(ahead: Vector3) -> void:
	var up := Vector3.UP * STEP_HEIGHT
	var raised := global_transform.translated(up)
	if test_move(global_transform, up) or test_move(raised, ahead):
		return
	var ledge := KinematicCollision3D.new()
	if test_move(raised.translated(ahead), -up, ledge) and ledge.get_normal().y > cos(floor_max_angle):
		global_position += ahead + up + ledge.get_travel()


func _on_damaged(hit: Hit) -> void:
	_stagger = config.stagger_time
	if hit.slow_seconds > 0.0:
		_slow_left = hit.slow_seconds
		_slow_scale = hit.slow_scale
		_body.show_cold(hit.slow_seconds)
	_body.react(hit)
	if hit.from_alex:
		alarmed.emit(self)


func _on_died(hit: Hit) -> void:
	_enter(State.DEAD)
	died.emit()
	_agent.avoidance_enabled = false
	$Shape.set_deferred("disabled", true)
	_body.fall(hit)
	await get_tree().create_timer(config.corpse_time, false, true).timeout
	queue_free()


func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)
