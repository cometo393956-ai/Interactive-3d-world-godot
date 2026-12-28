class_name Animal
extends CharacterBody3D
## A shy animal. It grazes and wanders near the place where it lives, and
## runs from Alex, from shots and from monsters. Flytraps bite it as well.

signal died(animal: Animal, by_alex: bool)
signal taken(animal: Animal)

enum State { REST, WALK, RUN, DEAD }

const GRAVITY := 20.0
const LOOK_INTERVAL := 0.25
const ARRIVE := 1.0
const STUCK_TIME := 0.3
const BLEND := 0.25
const MONSTER_MASK := 8
const MONSTER_FEAR := 9.0
const TURN_AWAY := 0.9

@export var model_turn := 0.0
## Length of one step cycle at speed 1, so the feet do not slide.
@export var walk_pace := 1.0
@export var run_pace := 7.0

var config: AnimalConfig
var player: Player
var ground: TestGround
var active_range := 110.0
var state := State.REST
## Set when a flytrap or a trap killed it, not Alex's gun.
var was_eaten := false

var _home := Vector3.ZERO
var _goal := Vector3.ZERO
var _left := 0.0
var _look_left := 0.0
var _stuck := 0.0
var _slow_left := 0.0
var _slow_scale := 1.0

@onready var health: Health = $Health
@onready var _model: Node3D = $Model
@onready var _anim: AnimationPlayer = $Model.find_child("AnimationPlayer")
@onready var _carcass: Interactable = $Carcass


func _ready() -> void:
	_home = global_position
	rotation.y = randf() * TAU
	health.setup(config.max_health)
	health.unaware = true
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_carcass.used.connect(_on_taken)
	for clip in [&"Idle", &"Look", &"Eat", &"Walk", &"Run", &"Fly"]:
		if _anim.has_animation(clip):
			_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_look_left = randf() * LOOK_INTERVAL
	_rest()
	_anim.advance(randf() * 3.0)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		_lie(delta)
		return
	_look_left -= delta
	if _look_left <= 0.0:
		_look_left = LOOK_INTERVAL
		var is_far := global_position.distance_squared_to(player.global_position) > active_range * active_range
		_anim.active = not is_far
		if is_far and state != State.RUN:
			return
		_watch_out()
	if not _anim.active and state != State.RUN:
		return
	_slow_left -= delta
	_left -= delta
	_live(delta)


func is_dead() -> bool:
	return health.is_dead()


## A flytrap, or something else that is not a gun, got it.
func take_hit(hit: Hit) -> void:
	was_eaten = not hit.from_alex
	velocity += hit.direction * hit.push
	health.apply_hit(hit)


## A shot was heard.
func hear_shot(from: Vector3) -> void:
	if state != State.DEAD and global_position.distance_to(from) < config.shot_range:
		scare(from)


func scare(from: Vector3) -> void:
	if state == State.DEAD:
		return
	var away := global_position - from
	away = Vector3(away.x, 0.0, away.z).normalized()
	if away == Vector3.ZERO:
		away = Vector3.FORWARD
	away = away.rotated(Vector3.UP, randf_range(-0.5, 0.5))
	var limit := ground.config.size * 0.5 - 12.0
	_goal = global_position + away * randf_range(config.flight.x, config.flight.y)
	# At the edge of the valley it runs along the border.
	_goal = Vector3(clampf(_goal.x, -limit, limit), 0.0, clampf(_goal.z, -limit, limit))
	_home = _goal
	_enter_run()


func speed_scale() -> float:
	return _slow_scale if _slow_left > 0.0 else 1.0


func _enter_run() -> void:
	state = State.RUN
	health.unaware = false
	_left = 12.0
	_play(&"Run", config.run_speed / run_pace)


func _rest() -> void:
	state = State.REST
	health.unaware = true
	_left = randf_range(config.pause.x, config.pause.y)
	var clips: Array[StringName] = []
	for clip: StringName in [&"Idle", &"Look", &"Eat"]:
		if _anim.has_animation(clip):
			clips.append(clip)
	_play(clips.pick_random(), 1.0)


func _walk() -> void:
	state = State.WALK
	health.unaware = true
	_left = 12.0
	var spot := Vector2(_home.x, _home.z) + Vector2.from_angle(randf() * TAU) * config.roam * sqrt(randf())
	_goal = Vector3(spot.x, 0.0, spot.y)
	_play(&"Walk", config.walk_speed / walk_pace)


## Looks for Alex and for monsters.
func _watch_out() -> void:
	var fear := config.fear_range * (config.crouch_scale if player.is_crouching else 1.0)
	if not player.is_dead() and global_position.distance_to(player.global_position) < fear:
		scare(player.global_position)
		return
	if state == State.RUN:
		return
	var query := PhysicsShapeQueryParameters3D.new()
	var reach := SphereShape3D.new()
	reach.radius = MONSTER_FEAR
	query.shape = reach
	query.collision_mask = MONSTER_MASK
	query.transform = Transform3D(Basis.IDENTITY, global_position)
	for found in get_world_3d().direct_space_state.intersect_shape(query, 6):
		if found.collider is Monster:
			scare(found.collider.global_position)
			return


func _live(delta: float) -> void:
	var speed := 0.0
	match state:
		State.REST:
			if _left <= 0.0:
				_walk()
		State.WALK, State.RUN:
			speed = config.walk_speed if state == State.WALK else config.run_speed
			if _gap_to_goal() < ARRIVE or _left <= 0.0:
				_rest()
				speed = 0.0
	_go(speed * speed_scale(), delta)


func _go(speed: float, delta: float) -> void:
	var way := _goal - global_position
	way = Vector3(way.x, 0.0, way.z).normalized() * speed
	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(way, config.acceleration * delta)
	velocity = Vector3(flat.x, velocity.y - GRAVITY * delta, flat.z)
	move_and_slide()
	if flat.length() > 0.2:
		rotation.y = lerp_angle(rotation.y, atan2(-flat.x, -flat.z), 1.0 - exp(-config.turn_speed * delta))
	# A tree in the way: go round it on the side that leads away from it.
	_stuck = _stuck + delta if speed > 0.0 and get_real_velocity().length() < speed * 0.3 else 0.0
	if _stuck > STUCK_TIME:
		_stuck = 0.0
		var ahead := _goal - global_position
		var left := ahead.rotated(Vector3.UP, TURN_AWAY)
		var right := ahead.rotated(Vector3.UP, -TURN_AWAY)
		var out := get_wall_normal() if is_on_wall() else Vector3(randf() - 0.5, 0.0, randf() - 0.5)
		_goal = global_position + (left if left.dot(out) > right.dot(out) else right)


func _gap_to_goal() -> float:
	return Vector2(_goal.x - global_position.x, _goal.z - global_position.z).length()


func _play(clip: StringName, speed: float) -> void:
	_anim.play(clip, BLEND, speed)


func _on_damaged(hit: Hit) -> void:
	if hit.slow_seconds > 0.0:
		_slow_left = hit.slow_seconds
		_slow_scale = hit.slow_scale
	if hit.from_alex:
		was_eaten = false
		Sounds.play_at(config.cry, global_position)
		scare(global_position - hit.direction)


func _on_died(hit: Hit) -> void:
	state = State.DEAD
	_anim.active = true
	_play(&"Die", 1.0)
	collision_layer = 0
	for box: Hurtbox in find_children("*", "Hurtbox"):
		box.set_deferred("collision_layer", 0)
	died.emit(self, hit == null or hit.from_alex)
	if was_eaten:
		_vanish(0.6)
		return
	_carcass.prompt = "Take the %s" % config.title.to_lower()


func _lie(delta: float) -> void:
	velocity = Vector3(velocity.x * 0.9, velocity.y - GRAVITY * delta, velocity.z * 0.9)
	move_and_slide()


func _on_taken() -> void:
	_carcass.prompt = ""
	for id in config.loot:
		player.bag.add(id, config.loot[id])
	taken.emit(self)
	_vanish(0.25)


func _vanish(seconds: float) -> void:
	var fade := create_tween()
	fade.tween_property(_model, "scale", _model.scale * 0.02, seconds)
	fade.tween_callback(queue_free)
