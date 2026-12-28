class_name Player
extends CharacterBody3D
## Alex: walk, sprint, crouch, jump, dodge, aim, fire from the hip, get
## hurt and die.

## A monster's blow landed.
signal was_hit(hit: Hit)
signal died

const FALL_LIMIT := -50.0
# Closer than this, the point ahead gives no useful direction.
const MIN_SHOT_GAP := 0.5
# Alex fires from the hip once he faces this close to the crosshair.
const HIP_FACING := deg_to_rad(15.0)
# Degrees the view jumps when a blow lands.
const HIT_JOLT := 4.0
const FALL_TIME := 0.6

@export var config: PlayerConfig
@export var input: PlayerInput

var is_crouching := false
var is_aiming := false
## Firing in third person, or just did: Alex faces the crosshair.
var is_hip_firing := false

var _spawn: Transform3D
var _height: float
var _hip_left := 0.0
var _dodge_left := 0.0
var _dodge_wait := 0.0
var _dodge_direction := Vector3.ZERO
var _shape: CapsuleShape3D
var _unhurt := 0.0

@onready var gun: Gun = $Gun
@onready var health: Health = $Health
@onready var interactor: Interactor = $Interactor
@onready var _collision: CollisionShape3D = $Collision
@onready var _visual: Node3D = $Visual
@onready var _camera_rig: CameraRig = $CameraRig


func _ready() -> void:
	_height = config.stand_height
	_shape = _collision.shape
	_apply_height()
	_camera_rig.setup(self)
	# The rig and the visual keep the facing; the body itself never turns.
	_visual.rotation.y = rotation.y
	rotation.y = 0.0
	_spawn = global_transform
	$Visual/Hand.setup(gun)
	health.setup(config.max_health)
	health.died.connect(func(_hit: Hit) -> void: _die())
	gun.fired.connect(_on_gun_fired)


func _physics_process(delta: float) -> void:
	_recover(delta)
	_update_crouch(delta)
	is_aiming = input.aim
	_hip_left = maxf(_hip_left - delta, 0.0)
	is_hip_firing = not is_aiming and (gun.wants_to_fire() or _hip_left > 0.0)

	if not is_on_floor():
		velocity.y -= config.gravity * delta
	var wants_jump := input.take_jump()
	if wants_jump and is_on_floor() and not is_crouching:
		velocity.y = sqrt(2.0 * config.gravity * config.jump_height)

	var local := Vector3(input.move.x, 0.0, -input.move.y).limit_length(1.0)
	var direction := local.rotated(Vector3.UP, _camera_rig.yaw)
	var acceleration := config.ground_acceleration if is_on_floor() else config.air_acceleration
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	_update_dodge(direction, delta)
	if _dodge_left > 0.0:
		horizontal = _dodge_direction * config.dodge_speed
	else:
		horizontal = horizontal.move_toward(direction * _current_speed(), acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()

	if is_aiming:
		_turn_to(_camera_rig.yaw, config.turn_speed, delta)
	elif is_hip_firing:
		_turn_to(_camera_rig.yaw, config.hip_turn_speed, delta)
	elif direction.length_squared() > 0.01:
		_turn_to(atan2(-direction.x, -direction.z), config.turn_speed, delta)

	if global_position.y < FALL_LIMIT:
		_respawn()


func is_dead() -> bool:
	return health.is_dead()


func take_hit(hit: Hit) -> void:
	if is_dead():
		return
	_unhurt = 0.0
	health.apply_hit(hit)
	velocity += hit.direction * hit.push
	_camera_rig.add_recoil(HIT_JOLT, randf_range(-HIT_JOLT, HIT_JOLT))
	was_hit.emit(hit)


## Point the camera orbits around, relative to the feet.
func pivot_height() -> float:
	return _height - config.pivot_below_head


## 0 in third person, 1 in first person.
func aim_blend() -> float:
	return _camera_rig.aim_blend


func is_ready_to_fire() -> bool:
	if is_aiming:
		return _camera_rig.aim_blend >= 1.0
	var off := absf(angle_difference(_visual.rotation.y, _camera_rig.yaw))
	return _camera_rig.aim_blend <= 0.0 and off < HIP_FACING


func eye_position() -> Vector3:
	return global_position + Vector3.UP * pivot_height()


func view_pitch() -> float:
	return _camera_rig.pitch


## Where the next shot goes from the eye: exactly at the crosshair while
## aiming, somewhere near it from the hip.
func shot_direction() -> Vector3:
	var view := _camera_rig.view_basis()
	if is_aiming:
		return -view.z
	var angle := deg_to_rad(gun.config.hip_spread) * sqrt(randf())
	var around := randf() * TAU
	var forward := view * Vector3(cos(around) * sin(angle), sin(around) * sin(angle), -cos(angle))
	# The camera is beside Alex, so go through the point it sees.
	var gap := _camera_rig.point_ahead(forward, eye_position()) - eye_position()
	return gap.normalized() if gap.length() > MIN_SHOT_GAP else forward


func set_body_visible(value: bool) -> void:
	_visual.visible = value


func _recover(delta: float) -> void:
	_unhurt += delta
	if _unhurt > config.recovery_delay:
		health.heal(config.recovery_speed * delta)


## He drops where he stands and no longer listens to the controls.
func _die() -> void:
	input = PlayerInput.new()
	add_child(input)
	create_tween().tween_property(_visual, "rotation:x", -PI * 0.5, FALL_TIME) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	died.emit()


## A quick hop the way Alex moves, or backwards from where he looks.
func _update_dodge(direction: Vector3, delta: float) -> void:
	_dodge_left = maxf(_dodge_left - delta, 0.0)
	_dodge_wait = maxf(_dodge_wait - delta, 0.0)
	if input.take_dodge() and is_on_floor() and _dodge_wait <= 0.0:
		var back := Vector3.BACK.rotated(Vector3.UP, _camera_rig.yaw)
		_dodge_direction = direction.normalized() if direction.length() > 0.1 else back
		_dodge_left = config.dodge_time
		_dodge_wait = config.dodge_cooldown


func _current_speed() -> float:
	if is_crouching:
		return config.crouch_speed
	if is_aiming:
		return config.aim_speed
	if is_hip_firing:
		return config.walk_speed
	return config.sprint_speed if input.sprint else config.walk_speed


func _turn_to(yaw: float, speed: float, delta: float) -> void:
	_visual.rotation.y = lerp_angle(_visual.rotation.y, yaw, 1.0 - exp(-speed * delta))


func _update_crouch(delta: float) -> void:
	if input.crouch:
		is_crouching = true
	elif is_crouching and _has_room_to_stand():
		is_crouching = false
	var target := config.crouch_height if is_crouching else config.stand_height
	if not is_equal_approx(_height, target):
		_height = move_toward(_height, target, config.crouch_transition_speed * delta)
		_apply_height()


func _has_room_to_stand() -> bool:
	return not test_move(global_transform, Vector3.UP * (config.stand_height - _height + 0.02))


func _apply_height() -> void:
	_shape.height = _height
	_collision.position.y = _height * 0.5
	_visual.scale.y = _height / config.stand_height


func _on_gun_fired(_end: Vector3, _normal: Vector3, _hit_something: bool) -> void:
	var kick := 1.0
	if not is_aiming:
		kick = gun.config.hip_recoil_multiplier
		_hip_left = config.hip_hold_time
	var side := randf_range(-gun.config.recoil_side, gun.config.recoil_side)
	_camera_rig.add_recoil(gun.config.recoil_up * kick, side * kick)


func _respawn() -> void:
	global_transform = _spawn
	velocity = Vector3.ZERO
	reset_physics_interpolation()
