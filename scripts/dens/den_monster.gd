class_name DenMonster
extends CharacterBody3D
## Something that lives in a cave or in the villa: a goblin, a spider, a
## snake. It walks about its room until it sees or hears Alex, then it hunts
## him and never gives up while he is in there.

signal woke
signal died

enum State { REST, WALK, HUNT, ATTACK, DEAD }

const GRAVITY := 20.0
const WORLD_MASK := 1
const LOOK_INTERVAL := 0.2
const PATH_INTERVAL := 0.35
const ARRIVE := 0.7
const STRIKE_MARGIN := 0.45
const REACH_HEIGHT := 1.8
const BLEND := 0.15
const FLASH_TIME := 0.16
const HEARING := 9.0
const ROOM := 1.1

## Seconds into the Attack clip when the blow lands.
@export var strike_at := 0.45
## Metres a second at which the Walk clip fits the ground.
@export var walk_pace := 1.4
## A clip for hunting, if there is one, and its speed.
@export var run_clip: StringName
@export var run_pace := 4.0
@export var eye_height := 0.8
## Other names for the clips Idle, Walk, Attack and Die in this model.
@export var clip_names: Dictionary[StringName, StringName] = {}
## Replaces the look of the whole model, for another colour of the same kind.
@export var skin: Material

var config: MonsterConfig
var den: Den
var player: Player
var strength := 1.0
var state := State.REST

var _home := Vector3.ZERO
var _goal := Vector3.ZERO
var _way := PackedVector3Array()
var _timer := 0.0
var _rest_for := 0.0
var _look_left := 0.0
var _path_left := 0.0
var _stagger := 0.0
var _slow_left := 0.0
var _slow_scale := 1.0
var _has_struck := false
var _flash_look := StandardMaterial3D.new()
var _flash: Tween
var _voice: Voice

@onready var health: Health = $Health
@onready var _model: Node3D = $Model
@onready var _anim: AnimationPlayer = $Model.find_child("AnimationPlayer")


func _ready() -> void:
	_home = global_position
	health.setup(config.max_health)
	health.unaware = true
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	health.burning_changed.connect(_show_burning)
	_voice = Voice.new(config.voice_name(), config.is_boss)
	add_child(_voice)
	_voice.listen_to(health)
	for clip: StringName in [&"Idle", &"Walk", run_clip]:
		clip = clip_names.get(clip, clip)
		if clip != &"" and _anim.has_animation(clip):
			_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_flash_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_look.albedo_color = Color(1, 0.95, 0.85, 0)
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = _flash_look
		if skin != null:
			mesh.set_surface_override_material(0, skin)
	_look_left = randf() * LOOK_INTERVAL
	_rest()
	_anim.advance(randf() * 2.0)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		velocity = Vector3(velocity.x * 0.88, velocity.y - GRAVITY * delta, velocity.z * 0.88)
		move_and_slide()
		return
	_timer += delta
	_stagger = maxf(_stagger - delta, 0.0)
	_slow_left -= delta
	_path_left -= delta
	_look_left -= delta
	if _look_left <= 0.0:
		_look_left = LOOK_INTERVAL
		if not is_hunting() and _notices():
			wake()
	var wish := Vector3.ZERO
	match state:
		State.REST:
			if _timer > _rest_for:
				_goal = den.spot_near(_home, 5.0)
				_enter(State.WALK)
		State.WALK:
			wish = _walk_to(_goal, config.wander_speed)
			if wish == Vector3.ZERO or _timer > 9.0:
				_rest()
		State.HUNT:
			wish = _hunt()
		State.ATTACK:
			_attack()
	if _stagger > 0.0:
		wish = Vector3.ZERO
	_move(wish * speed_scale(), delta)


func is_hunting() -> bool:
	return state == State.HUNT or state == State.ATTACK


func speed_scale() -> float:
	return _slow_scale if _slow_left > 0.0 else 1.0


## Something other than a pellet hurt it.
func take_hit(hit: Hit) -> void:
	velocity += hit.direction * hit.push
	health.apply_hit(hit)


## It has noticed Alex, and so have the others close by.
func wake() -> void:
	if state == State.DEAD or is_hunting():
		return
	health.unaware = false
	_enter(State.HUNT)
	_voice.show_mood(true)
	_voice.say(&"notice")
	woke.emit()
	for other in den.guards:
		if other != self and other.global_position.distance_to(global_position) < config.alert_radius:
			other.wake()


func _notices() -> bool:
	if player.is_dead():
		return false
	var gap := global_position.distance_to(player.global_position)
	var sight := config.sight_range * (config.crouch_sight_scale if player.is_crouching else 1.0)
	return gap < sight and _sees_player()


func _sees_player() -> bool:
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * eye_height, player.eye_position(), WORLD_MASK)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Override for other attacks. Returns where it wants to go, as a speed.
func _hunt() -> Vector3:
	if player.is_dead():
		_rest()
		return Vector3.ZERO
	if _can_reach(config.attack_range):
		_start_attack()
		return Vector3.ZERO
	return _walk_to(player.global_position, config.chase_speed)


func _can_reach(reach: float) -> bool:
	var gap := player.global_position - global_position
	return Vector2(gap.x, gap.z).length() <= reach and absf(gap.y) < REACH_HEIGHT and _sees_player()


## Straight ahead when nothing is between, else by the free squares.
func _walk_to(goal: Vector3, speed: float) -> Vector3:
	if _flat(goal - global_position).length() < ARRIVE:
		return Vector3.ZERO
	if _path_left <= 0.0:
		_path_left = PATH_INTERVAL
		_way.clear()
		if not den.is_clear(global_position, goal):
			_way = den.path(global_position, goal)
			# The first points may lie behind it already.
			while _way.size() > 1 and den.is_clear(global_position, _way[1]):
				_way.remove_at(0)
	while not _way.is_empty() and _flat(_way[0] - global_position).length() < ARRIVE:
		_way.remove_at(0)
	var next := _way[0] if not _way.is_empty() else goal
	return _flat(next - global_position).normalized() * speed


func _start_attack() -> void:
	_has_struck = false
	_enter(State.ATTACK)
	_voice.say(&"attack")


func _attack() -> void:
	if not _has_struck and _timer >= config.windup_time:
		_has_struck = true
		if _can_reach(config.attack_range + STRIKE_MARGIN):
			_strike(config.attack_damage)
	if _timer >= config.windup_time + config.recover_time:
		_enter(State.HUNT)


func _strike(damage: float) -> void:
	var hit := Hit.new()
	hit.damage = damage * strength
	hit.position = player.eye_position()
	hit.direction = _flat(player.global_position - global_position).normalized()
	hit.push = config.attack_push
	player.take_hit(hit)


func _move(wish: Vector3, delta: float) -> void:
	if wish != Vector3.ZERO:
		# Nobody walks into the others.
		for other in den.guards:
			var gap := _flat(global_position - other.global_position)
			if other != self and gap.length() < ROOM and gap != Vector3.ZERO:
				wish += gap.normalized() * (ROOM - gap.length()) * 3.0
	var flat := _flat(velocity).move_toward(wish, config.acceleration * delta)
	velocity = Vector3(flat.x, velocity.y - GRAVITY * delta, flat.z)
	move_and_slide()
	var face := _flat(player.global_position - global_position) if is_hunting() and (state == State.ATTACK or flat.length() < 0.3) else flat
	if face.length() > 0.2:
		rotation.y = lerp_angle(rotation.y, atan2(face.x, face.z), 1.0 - exp(-config.turn_speed * delta))
	if state == State.WALK or state == State.HUNT:
		_show_walk(flat.length())


func _show_walk(speed: float) -> void:
	if speed < 0.25:
		_play(&"Idle", 1.0)
	elif state == State.HUNT and run_clip != &"":
		_play(run_clip, clampf(speed / run_pace, 0.5, 2.0))
	else:
		_play(&"Walk", clampf(speed / walk_pace, 0.4, 3.0))


func _rest() -> void:
	_rest_for = randf_range(config.wander_pause.x, config.wander_pause.y)
	health.unaware = true
	_enter(State.REST)


func _enter(next: State) -> void:
	state = next
	_timer = 0.0
	_path_left = 0.0
	if next == State.REST:
		_play(&"Idle", 1.0)
	elif next == State.ATTACK:
		_anim.stop(true)
		_play(&"Attack", strike_at / config.windup_time)


func _play(clip: StringName, speed: float) -> void:
	clip = clip_names.get(clip, clip)
	if _anim.current_animation != clip:
		_anim.play(clip, BLEND, speed)
	else:
		_anim.speed_scale = 1.0
		_anim.play(clip, -1.0, speed)


func _on_damaged(hit: Hit) -> void:
	_stagger = config.stagger_time
	if hit.slow_seconds > 0.0:
		_slow_left = hit.slow_seconds
		_slow_scale = hit.slow_scale
	if hit.from_alex:
		wake()
	if _flash != null:
		_flash.kill()
	_flash_look.albedo_color.a = 0.55
	_flash = create_tween()
	_flash.tween_property(_flash_look, "albedo_color:a", 0.0, FLASH_TIME)


func _show_burning(burning: bool) -> void:
	_flash_look.albedo_color = Color(1.0, 0.5, 0.15, 0.0) if burning else Color(1, 0.95, 0.85, 0)


func _on_died(_hit: Hit) -> void:
	state = State.DEAD
	collision_layer = 0
	for box: Hurtbox in find_children("*", "Hurtbox"):
		box.set_deferred("collision_layer", 0)
	_play(&"Die", 1.0)
	died.emit()
	await get_tree().create_timer(config.corpse_time, false, true).timeout
	var sink := create_tween()
	sink.tween_property(_model, "position:y", -1.5, 1.2)
	sink.tween_callback(queue_free)


func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)
