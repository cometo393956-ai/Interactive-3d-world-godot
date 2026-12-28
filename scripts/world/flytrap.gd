class_name Flytrap
extends StaticBody3D
## A giant flytrap. It sits still with its jaws almost shut, opens wide when
## somebody comes near, and bites whoever comes too close: Alex, monsters or
## animals. Shots kill it.

signal bit(victim: Node3D)
signal died

enum State { STILL, WARN, WINDUP, BITE, DEAD }

const PREY_MASK := 2 | 8 # player, monster
const LOOK_INTERVAL := 0.15
# Whoever is this much higher or lower is out of reach.
const REACH_HEIGHT := 2.4
# A bite lands on whoever is still this much beyond the bite range.
const BITE_MARGIN := 0.35
# Seconds the jaws take to get there, and stay shut.
const SNAP_TIME := 0.1
const HOLD_TIME := 0.45
# From the hinge of the jaws to the middle of the mouth, at size 1.
const MOUTH := 0.55
const STALK_BONES := 6
# Farther from Alex than this it does not move at all.
const MOVE_RANGE := 90.0
const HURT_TIME := 0.18
# How the parts of the mouth share its opening.
const UPPER_SHARE := 0.62

@export var look: ShaderMaterial

var state := State.STILL
## 0 shut, about 1.3 wide open.
var gape := 0.1

var _config: FlytrapConfig
var _forest: Forest
var _player: Player
var _size := 1.0
var _timer := 0.0
var _look_left := 0.0
var _calm_left := 0.0
var _cooldown := 0.0
var _life := 0.0
var _prey: Node3D
# Where it turns its head, as a yaw, and where the bite goes.
var _yaw := 0.0
var _rest_yaw := 0.0
var _aim := Vector3.ZERO
# The hinge of the jaws and how far it looks up, both smoothed.
var _head := Vector3(0.0, 1.6, 0.3)
var _pitch := -0.3
var _flash := 0.0
var _wilt := 0.0
var _query := PhysicsShapeQueryParameters3D.new()

@onready var health: Health = $Health
@onready var _model: Node3D = $Model
@onready var _skeleton: Skeleton3D = $Model.find_child("Skeleton3D")
@onready var _mesh: MeshInstance3D = _skeleton.find_children("*", "MeshInstance3D", true, false)[0]
@onready var _head_box: Hurtbox = $HeadHurtbox
@onready var _stalk_box: Hurtbox = $StalkHurtbox
@onready var _sounds: Dictionary[StringName, AudioStreamPlayer3D] = {
	&"open": $Open, &"bite": $Bite, &"hurt": $Hurt, &"die": $Die}


func setup(config: FlytrapConfig, forest: Forest, player: Player, size: float, turn: float) -> void:
	_config = config
	_forest = forest
	_player = player
	_size = size
	_rest_yaw = turn
	_yaw = turn
	_life = turn * 10.0


func _ready() -> void:
	health.setup(_config.max_health)
	health.unaware = true
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_mesh.material_override = look
	# The bones carry it far out of its box at rest.
	_mesh.custom_aabb = AABB(Vector3(-3.5, -0.5, -3.5), Vector3(7.0, 4.5, 7.0))
	var reach := SphereShape3D.new()
	reach.radius = _config.warn_range
	_query.shape = reach
	_query.collision_mask = PREY_MASK
	_query.transform = Transform3D(Basis.IDENTITY, global_position)
	_look_left = randf() * LOOK_INTERVAL
	_pose()


func _physics_process(delta: float) -> void:
	_timer += delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	if state == State.DEAD:
		if _timer < 3.0:
			_move(delta)
		return
	_look_left -= delta
	if _look_left <= 0.0:
		_look_left = LOOK_INTERVAL
		_prey = _find_prey()
	_calm_left = _config.calm_time if _prey != null else _calm_left - delta
	match state:
		State.STILL:
			if _prey != null or _calm_left > 0.0:
				_open()
		State.WARN: _warn()
		State.WINDUP:
			if is_instance_valid(_prey):
				_aim = _chest_of(_prey)
			if _timer >= _config.windup_time:
				_enter(State.BITE)
				_strike()
		State.BITE:
			if _timer >= SNAP_TIME + HOLD_TIME:
				_enter(State.WARN)
	if global_position.distance_squared_to(_player.global_position) < MOVE_RANGE * MOVE_RANGE or state != State.STILL:
		_move(delta)


func _open() -> void:
	_enter(State.WARN)
	_sounds[&"open"].play()
	_forest.puff_snow(global_position + _mouth())


func _warn() -> void:
	if _prey == null:
		if _calm_left <= 0.0:
			_enter(State.STILL)
		return
	# The jaws must be open before it can bite.
	if _cooldown <= 0.0 and gape > 0.8 and _gap_to(_prey) <= _config.bite_range:
		_aim = _chest_of(_prey)
		_enter(State.WINDUP)


## The jaws shut now, on whoever has not got out of the way.
func _strike() -> void:
	_cooldown = _config.cooldown
	_sounds[&"bite"].play()
	if not is_instance_valid(_prey) or _is_dead(_prey) or _gap_to(_prey) > _config.bite_range + BITE_MARGIN:
		return
	var hit := Hit.new()
	hit.damage = _config.damage if _prey == _player else _config.prey_damage
	hit.position = _aim
	hit.direction = _flat(_prey.global_position - global_position).normalized()
	hit.push = _config.push
	hit.from_alex = false
	_prey.take_hit(hit)
	bit.emit(_prey)


func _enter(next: State) -> void:
	state = next
	_timer = 0.0
	health.unaware = state == State.STILL


## The closest living thing on the snow around it.
func _find_prey() -> Node3D:
	var best: Node3D = null
	var best_gap := INF
	for found in get_world_3d().direct_space_state.intersect_shape(_query, 16):
		var body: Node3D = found.collider
		if not body.has_method("take_hit") or _is_dead(body) or absf(body.global_position.y - global_position.y) > REACH_HEIGHT:
			continue
		var gap := _gap_to(body)
		if gap < best_gap:
			best = body
			best_gap = gap
	return best


func _is_dead(body: Node3D) -> bool:
	return (body.get("health") as Health).is_dead()


func _gap_to(body: Node3D) -> float:
	return _flat(body.global_position - global_position).length()


func _chest_of(body: Node3D) -> Vector3:
	return body.global_position + Vector3.UP * 1.25


func _on_damaged(hit: Hit) -> void:
	_calm_left = _config.calm_time
	_flash = 1.0
	_head += _model.basis.inverse() * hit.direction * 0.25
	if not _sounds[&"hurt"].playing:
		_sounds[&"hurt"].play()


func _on_died(_hit: Hit) -> void:
	_enter(State.DEAD)
	_sounds[&"die"].play()
	for box: Hurtbox in [_head_box, _stalk_box]:
		box.set_deferred("collision_layer", 0)
	$Solid.set_deferred("disabled", true)
	died.emit()


## Brings the head, jaws and colours a step closer to what its state asks.
func _move(delta: float) -> void:
	_life += delta
	var goal := Vector3.ZERO # Out in front, height, to the side.
	var tilt := 0.0
	var open := 0.0
	var speed := 5.0
	var turn := _rest_yaw
	if state != State.STILL and is_instance_valid(_prey):
		var way := _prey.global_position - global_position
		turn = atan2(-way.x, -way.z)
	elif state != State.STILL:
		turn = _yaw
	match state:
		State.STILL:
			goal = Vector3(0.28, 1.62 + 0.02 * sin(_life * 0.9), 0.0)
			tilt = -0.28
			open = 0.10 + 0.03 * sin(_life * 0.9)
			speed = 2.0
		State.WARN:
			goal = Vector3(0.02, 2.0 + 0.05 * sin(_life * 3.1), 0.22 * sin(_life * 1.9))
			tilt = 0.05
			open = 1.12 + 0.10 * sin(_life * 5.0)
		State.WINDUP:
			goal = Vector3(-0.55, 1.85, 0.0)
			tilt = 0.25
			open = 1.4
			speed = 9.0
		State.BITE:
			var way := _aim - global_position
			goal = Vector3(minf(_flat(way).length() / _size - MOUTH, _config.bite_range), way.y / _size, 0.04 * sin(_life * 45.0))
			tilt = -0.12
			speed = 42.0 if _timer < SNAP_TIME + 0.08 else 20.0
			open = 0.0 if _timer > SNAP_TIME * 0.4 else 1.3
			turn = atan2(-way.x, -way.z)
		State.DEAD:
			goal = Vector3(1.25, 0.24, 0.35)
			tilt = -0.5
			open = 0.45
			speed = 2.6
			turn = _yaw
	var mix := 1.0 - exp(-speed * delta)
	_yaw = lerp_angle(_yaw, turn, mix)
	_head = _head.lerp(Vector3(goal.z, goal.y, goal.x), mix)
	_pitch = lerpf(_pitch, tilt, mix)
	gape = lerpf(gape, open, 1.0 - exp(-speed * 1.3 * delta))
	_flash = move_toward(_flash, 0.0, delta / HURT_TIME)
	_wilt = move_toward(_wilt, 1.0 if state == State.DEAD else 0.0, delta / 2.5)
	_mesh.set_instance_shader_parameter(&"flash", _flash)
	_mesh.set_instance_shader_parameter(&"wilt", _wilt)
	_pose()


## Lays the stalk's bones along a curve from the foot to the head, and
## turns the jaws. In the model, z is ahead.
func _pose() -> void:
	_model.basis = Basis(Vector3.UP, _yaw + PI).scaled(Vector3.ONE * _size)
	var ahead := Vector3(_head.x * 0.4, sin(_pitch), cos(_pitch)).normalized()
	var right := Vector3.UP.cross(ahead).normalized()
	var head := Basis(right, ahead.cross(right), ahead)
	var bend := Vector3(-_head.x * 0.3, _head.y * 0.75, -0.42 - _head.z * 0.12)
	var end := _head - ahead * 0.55 - Vector3.UP * 0.1
	var bones: Array[Transform3D] = []
	for i in STALK_BONES:
		var t := float(i) / (STALK_BONES - 1)
		var along := Vector3.ZERO.bezier_derivative(bend, end, _head, t).normalized()
		var side := (right - along * along.dot(right)).normalized()
		bones.append(Transform3D(Basis(side, along, side.cross(along)), Vector3.ZERO.bezier_interpolate(bend, end, _head, t)))
	bones.append(Transform3D(head, _head))
	var hinge := _head + ahead * 0.02
	bones.append(Transform3D(head * Basis(Vector3.RIGHT, -gape * UPPER_SHARE), hinge))
	bones.append(Transform3D(head * Basis(Vector3.RIGHT, gape * (1.0 - UPPER_SHARE)), hinge))
	for i in bones.size():
		var parent := _skeleton.get_bone_parent(i)
		_skeleton.set_bone_pose(i, bones[i] if parent < 0 else bones[parent].affine_inverse() * bones[i])
	_head_box.position = _model.basis * (_head + ahead * 0.45)
	var middle := _model.basis * (_head * 0.5 + Vector3.BACK * -0.1)
	_stalk_box.position = middle
	var up := (_model.basis * _head).normalized()
	_stalk_box.basis = Basis(Quaternion(Vector3.UP, up))


func _mouth() -> Vector3:
	return _model.basis * (_head + Vector3.BACK * MOUTH)


func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)
