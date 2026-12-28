class_name CameraRig
extends Node3D
## Third-person camera: orbits the player and moves closer when blocked.
## While aiming it slides into Alex's eyes and becomes first person.

# View angle of the rifle's plain sights.
const PLAIN_SIGHTS := 52.0
const HIDE_BODY_DISTANCE := 0.9
const WORLD_LAYER := 1
const ALIGN_SPEED := 25.0
const SIGHT_RANGE := 220.0
const ZOOM_SPEED := 8.0
# Closer than this the correction would swing the view too far.
const ALIGN_MIN_DISTANCE := 2.0

var yaw := 0.0
var pitch := deg_to_rad(-12.0)
## 0 in third person, 1 in first person.
var aim_blend := 0.0

var _player: Player
var _config: PlayerConfig
var _distance_ratio := 1.0
var _was_aiming := false
var _zoom := 1.0
# Extra pitch (x) and yaw (y) on top of where the player looks.
var _recoil := Vector2.ZERO
var _align := Vector2.ZERO
var _query := PhysicsShapeQueryParameters3D.new()

@onready var camera: Camera3D = $Camera


func setup(player: Player) -> void:
	_player = player
	_config = player.config
	yaw = player.global_rotation.y
	camera.fov = _config.field_of_view
	var sphere := SphereShape3D.new()
	sphere.radius = _config.camera_radius
	_query.shape = sphere
	_query.collision_mask = WORLD_LAYER


func _process(delta: float) -> void:
	if _player == null:
		return
	if _player.is_aiming and not _was_aiming:
		_align_to_crosshair()
	_was_aiming = _player.is_aiming
	aim_blend = move_toward(aim_blend, 1.0 if _player.is_aiming else 0.0, delta / _config.aim_time)
	_align *= exp(-ALIGN_SPEED * delta)
	_recoil *= exp(-_player.gun.config.recoil_recovery * delta)

	var is_perched := _player.is_perched()
	var aim_speed := _config.aim_sensitivity_scale * (_config.tree_sensitivity if is_perched else 1.0)
	# A strong scope turns more slowly, or nobody could hit anything.
	aim_speed *= minf(_player.gun.config.aim_field_of_view / PLAIN_SIGHTS, 1.0)
	var sensitivity := _config.mouse_sensitivity * Settings.mouse * lerpf(1.0, aim_speed, aim_blend)
	var look := _player.input.take_look() * deg_to_rad(sensitivity)
	yaw = wrapf(yaw - look.x, -PI, PI)
	pitch = clampf(pitch - look.y, deg_to_rad(_config.tree_min_pitch if is_perched else _config.min_pitch), deg_to_rad(_config.max_pitch))

	var view := view_basis()
	var feet := _player.get_global_transform_interpolated().origin
	var pivot := feet + Vector3.UP * _player.pivot_height()
	var offset := view * Vector3(_config.shoulder_offset, 0.0, _config.camera_distance)

	# Come in at once when something is in the way, ease back out afterwards.
	var free_ratio := _free_ratio(pivot, offset)
	if free_ratio < _distance_ratio:
		_distance_ratio = free_ratio
	else:
		var weight := 1.0 - exp(-_config.camera_return_speed * delta)
		_distance_ratio = lerpf(_distance_ratio, free_ratio, weight)

	var slide := smoothstep(0.0, 1.0, aim_blend)
	var reach := _distance_ratio * (1.0 - slide)
	camera.global_transform = Transform3D(view, pivot + offset * reach)
	_zoom = lerpf(_zoom, _config.tree_zoom if is_perched else 1.0, 1.0 - exp(-ZOOM_SPEED * delta))
	camera.fov = lerpf(_config.field_of_view, _player.gun.config.aim_field_of_view * _zoom, slide)
	_player.set_body_visible(offset.length() * reach > HIDE_BODY_DISTANCE)


## Where the camera looks, with recoil.
func view_basis() -> Basis:
	return Basis.from_euler(Vector3(pitch + _align.x + _recoil.x, yaw + _align.y + _recoil.y, 0.0))


func add_recoil(up_degrees: float, side_degrees: float) -> void:
	_recoil += Vector2(deg_to_rad(up_degrees), deg_to_rad(side_degrees))


## What the camera sees in this direction. Starts level with the eye, so
## nothing behind Alex counts.
func point_ahead(forward: Vector3, eye: Vector3) -> Vector3:
	var from := camera.global_position + forward * maxf(forward.dot(eye - camera.global_position), 0.0)
	var to := from + forward * SIGHT_RANGE
	var ray := PhysicsRayQueryParameters3D.create(from, to, Gun.SHOT_MASK)
	ray.collide_with_areas = true
	return get_world_3d().direct_space_state.intersect_ray(ray).get("position", to)


## The third-person camera sits beside Alex, so its crosshair and his eyes
## point at different spots. Turn his eyes to the spot the player chose.
func _align_to_crosshair() -> void:
	var eye := _player.get_global_transform_interpolated().origin + Vector3.UP * _player.pivot_height()
	var gap := point_ahead(-camera.global_basis.z, eye) - eye
	if gap.length() < ALIGN_MIN_DISTANCE:
		return
	var new_pitch := asin(gap.normalized().y)
	var new_yaw := atan2(-gap.x, -gap.z)
	_align = Vector2(pitch - new_pitch, angle_difference(new_yaw, yaw))
	pitch = new_pitch
	yaw = new_yaw


## How much of the offset (0..1) the camera can travel before hitting the world.
func _free_ratio(from: Vector3, offset: Vector3) -> float:
	_query.transform = Transform3D(Basis.IDENTITY, from)
	_query.motion = offset
	return get_world_3d().direct_space_state.cast_motion(_query)[0]
