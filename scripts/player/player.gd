class_name Player
extends CharacterBody3D
## Alex: walk, sprint, crouch, jump, dodge, aim, fire from the hip, sit in
## a tree, get hurt and die.

## A monster's blow landed.
signal was_hit(hit: Hit)
signal died
signal dodged
## He pressed the key for food or a potion, but there is a reason not to.
signal quick_use_failed(reason: String)

const FALL_LIMIT := -50.0
# Closer than this, the point ahead gives no useful direction.
const MIN_SHOT_GAP := 0.5
# Alex fires from the hip once he faces this close to the crosshair.
const HIP_FACING := deg_to_rad(15.0)
# Degrees the view jumps when a blow lands.
const HIT_JOLT := 4.0
# Speed out and up with which he drops from a tree.
const SHAKEN_OFF := Vector2(3.6, 1.5)

@export var config: PlayerConfig
@export var input: PlayerInput

var is_crouching := false
var is_aiming := false
## Firing in third person, or just did: Alex faces the crosshair.
var is_hip_firing := false
## Below 1 in deep mud.
var ground_slows := 1.0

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
@onready var climber: Climber = $Climber
@onready var progress: Progress = $Progress
@onready var hunger: Hunger = $Hunger
@onready var bag: Bag = $Bag
@onready var effects: Effects = $Effects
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
	$Visual/Alex.setup(self)
	health.setup(config.max_health)
	health.died.connect(func(_hit: Hit) -> void: _die())
	gun.shot_done.connect(func(_hit: bool) -> void: _on_gun_fired(Vector3.ZERO, Vector3.UP, false))


func _physics_process(delta: float) -> void:
	_recover(delta)
	_use_quick_keys()
	is_aiming = input.aim and not climber.is_moving()
	_hip_left = maxf(_hip_left - delta, 0.0)
	is_hip_firing = not is_aiming and not climber.is_moving() and (gun.wants_to_fire() or _hip_left > 0.0)
	if climber.tree != null:
		_stay_in_tree(delta)
		return
	_update_crouch(delta)

	if not is_on_floor():
		velocity.y -= config.gravity * delta
	var wants_jump := input.take_jump()
	if wants_jump and is_on_floor() and not is_crouching:
		velocity.y = sqrt(2.0 * config.gravity * config.jump_height)

	var local := Vector3(input.move.x, 0.0, -input.move.y).limit_length(1.0)
	var direction := local.rotated(Vector3.UP, _camera_rig.yaw)
	var acceleration := config.ground_acceleration if is_on_floor() else config.air_acceleration
	if climber.is_falling:
		acceleration = 0.0
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	_update_dodge(direction, delta)
	if _dodge_left > 0.0:
		horizontal = _dodge_direction * config.dodge_speed
	else:
		horizontal = horizontal.move_toward(direction * _current_speed(), acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()
	if climber.take_landing():
		_hurt_by_fall()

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
	if bag.has_armour:
		hit.damage *= 1.0 - progress.config.armour_share
	velocity += hit.direction * hit.push
	health.apply_hit(hit)
	_camera_rig.add_recoil(HIT_JOLT, randf_range(-HIT_JOLT, HIT_JOLT))
	was_hit.emit(hit)


## Loses health without a blow, as in the clouds.
func drain(amount: float) -> void:
	_unhurt = 0.0
	health.lose(amount)


## Monsters shook him out of his tree.
func shake_off(tree: ClimbTree) -> void:
	var out := Vector3.FORWARD.rotated(Vector3.UP, climber.facing(_camera_rig.yaw))
	if out.dot(global_position - tree.global_position) < 0.0:
		out = -out
	climber.fall(out * SHAKEN_OFF.x + Vector3.UP * SHAKEN_OFF.y)
	_camera_rig.add_recoil(HIT_JOLT, HIT_JOLT)


## A small jolt that does not move the crosshair for long.
func jolt(degrees: float) -> void:
	_camera_rig.add_recoil(degrees, randf_range(-degrees, degrees))


## On his branch he holds the gun still and sees farther through the sights.
func is_perched() -> bool:
	return climber.pose == Climber.Pose.SITTING


## He looks through the scope of his gun.
func is_scoped() -> bool:
	return gun.config.has_scope and is_aiming and _camera_rig.aim_blend >= 0.95 and not gun.is_reloading()


func set_solid(value: bool) -> void:
	_collision.disabled = not value


## Point the camera orbits around, relative to the feet.
func pivot_height() -> float:
	return _height - config.pivot_below_head


## 0 in third person, 1 in first person.
func aim_blend() -> float:
	return _camera_rig.aim_blend


func is_ready_to_fire() -> bool:
	if climber.is_moving():
		return false
	if is_aiming:
		return _camera_rig.aim_blend >= 1.0
	var off := absf(angle_difference(_visual.rotation.y, _camera_rig.yaw))
	return _camera_rig.aim_blend <= 0.0 and off < HIP_FACING


func eye_position() -> Vector3:
	return global_position + Vector3.UP * pivot_height()


## The way he looks, seen from above.
func view_yaw() -> float:
	return _camera_rig.yaw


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


## Turns him and the camera at once.
func look_along(yaw: float) -> void:
	_camera_rig.yaw = yaw
	_camera_rig.pitch = 0.0
	_visual.rotation.y = yaw


func set_body_visible(value: bool) -> void:
	_visual.visible = value


## How much stronger his shots are: his level and what he ate.
func damage_scale() -> float:
	return progress.damage_scale() * effects.damage_scale()


## Tells everyone who listens that he has another most health now.
func reset_health() -> void:
	health.setup(progress.max_health())


## The start of a day he has saved.
func wake_up_at(place: Vector3) -> void:
	reset_health()
	global_position = place + Vector3.UP * 0.1
	velocity = Vector3.ZERO
	reset_physics_interpolation()


func _use_quick_keys() -> void:
	if input.take_food():
		var food := bag.next_food()
		if food != null:
			bag.use(food.id)
		else:
			quick_use_failed.emit("You are full" if hunger.fullness >= Bag.FULL else "You have nothing to eat")
	if input.take_potion() and not bag.use(&"potion"):
		quick_use_failed.emit("You are healthy" if bag.count(&"potion") > 0 else "You have no healing potion")


func _recover(delta: float) -> void:
	_unhurt += delta
	if hunger.is_empty():
		return
	if _unhurt > config.recovery_delay:
		health.heal(config.recovery_speed * delta)


## In a tree he can look, aim and shoot, but not walk.
func _stay_in_tree(delta: float) -> void:
	input.take_jump()
	input.take_dodge()
	velocity = Vector3.ZERO
	is_crouching = false
	_grow_to(config.stand_height, delta)
	climber.update(delta)
	var yaw := _camera_rig.yaw if is_aiming or is_hip_firing or climber.tree == null else climber.facing(_camera_rig.yaw)
	_turn_to(yaw, config.hip_turn_speed if is_hip_firing else config.turn_speed, delta)


func _hurt_by_fall() -> void:
	var hit := Hit.new()
	hit.damage = config.fall_damage
	hit.position = global_position
	take_hit(hit)


## He drops where he stands and no longer listens to the controls.
func _die() -> void:
	climber.fall(Vector3.ZERO)
	input = PlayerInput.new()
	add_child(input)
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
		dodged.emit()


func _current_speed() -> float:
	if is_crouching:
		return config.crouch_speed
	if is_aiming:
		return config.aim_speed
	if is_hip_firing:
		return config.walk_speed
	return (config.sprint_speed if input.sprint else config.walk_speed) * effects.speed_scale() * ground_slows


func _turn_to(yaw: float, speed: float, delta: float) -> void:
	_visual.rotation.y = lerp_angle(_visual.rotation.y, yaw, 1.0 - exp(-speed * delta))


func _update_crouch(delta: float) -> void:
	if input.crouch:
		is_crouching = true
	elif is_crouching and _has_room_to_stand():
		is_crouching = false
	_grow_to(config.crouch_height if is_crouching else config.stand_height, delta)


func _grow_to(target: float, delta: float) -> void:
	if not is_equal_approx(_height, target):
		_height = move_toward(_height, target, config.crouch_transition_speed * delta)
		_apply_height()


func _has_room_to_stand() -> bool:
	return not test_move(global_transform, Vector3.UP * (config.stand_height - _height + 0.02))


func _apply_height() -> void:
	_shape.height = _height
	_collision.position.y = _height * 0.5


func _on_gun_fired(_end: Vector3, _normal: Vector3, _hit_something: bool) -> void:
	var kick := 1.0
	if not is_aiming:
		kick = gun.config.hip_recoil_multiplier
		_hip_left = config.hip_hold_time
	if is_perched():
		kick *= config.tree_recoil
	var side := randf_range(-gun.config.recoil_side, gun.config.recoil_side)
	_camera_rig.add_recoil(gun.config.recoil_up * kick, side * kick)


func _respawn() -> void:
	global_transform = _spawn
	velocity = Vector3.ZERO
	reset_physics_interpolation()
