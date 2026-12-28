class_name Player
extends CharacterBody3D
## Alex: walk, sprint, crouch, jump and aim.

const FALL_LIMIT := -50.0

@export var config: PlayerConfig
@export var input: PlayerInput

var is_crouching := false
var is_aiming := false

var _spawn: Transform3D
var _height: float
var _shape: CapsuleShape3D

@onready var gun: Gun = $Gun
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
	$Visual/Hand.add_child(gun.config.model.instantiate())
	gun.fired.connect(_on_gun_fired)


func _physics_process(delta: float) -> void:
	_update_crouch(delta)
	is_aiming = input.aim

	if not is_on_floor():
		velocity.y -= config.gravity * delta
	var wants_jump := input.take_jump()
	if wants_jump and is_on_floor() and not is_crouching:
		velocity.y = sqrt(2.0 * config.gravity * config.jump_height)

	var local := Vector3(input.move.x, 0.0, -input.move.y).limit_length(1.0)
	var direction := local.rotated(Vector3.UP, _camera_rig.yaw)
	var acceleration := config.ground_acceleration if is_on_floor() else config.air_acceleration
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.move_toward(direction * _current_speed(), acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()

	if is_aiming or direction.length_squared() > 0.01:
		var target := _camera_rig.yaw if is_aiming else atan2(-direction.x, -direction.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, target, 1.0 - exp(-config.turn_speed * delta))

	if global_position.y < FALL_LIMIT:
		_respawn()


## Point the camera orbits around, relative to the feet.
func pivot_height() -> float:
	return _height - config.pivot_below_head


## 0 in third person, 1 in first person.
func aim_blend() -> float:
	return _camera_rig.aim_blend


func is_ready_to_fire() -> bool:
	return is_aiming and _camera_rig.aim_blend >= 1.0


## From the eye along the crosshair (-Z).
func aim_transform() -> Transform3D:
	var eye := global_position + Vector3.UP * pivot_height()
	return Transform3D(_camera_rig.view_basis(), eye)


func set_body_visible(value: bool) -> void:
	_visual.visible = value


func _current_speed() -> float:
	if is_crouching:
		return config.crouch_speed
	if is_aiming:
		return config.aim_speed
	return config.sprint_speed if input.sprint else config.walk_speed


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
	var side := randf_range(-gun.config.recoil_side, gun.config.recoil_side)
	_camera_rig.add_recoil(gun.config.recoil_up, side)


func _respawn() -> void:
	global_transform = _spawn
	velocity = Vector3.ZERO
	reset_physics_interpolation()
