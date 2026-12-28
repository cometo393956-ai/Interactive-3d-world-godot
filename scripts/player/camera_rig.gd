class_name CameraRig
extends Node3D
## Third-person camera: orbits the player and moves closer when blocked.

const HIDE_BODY_DISTANCE := 0.9
const WORLD_LAYER := 1

var yaw := 0.0
var pitch := deg_to_rad(-12.0)

var _player: Player
var _config: PlayerConfig
var _distance_ratio := 1.0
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
	var look := _player.input.take_look() * deg_to_rad(_config.mouse_sensitivity)
	yaw = wrapf(yaw - look.x, -PI, PI)
	pitch = clampf(pitch - look.y, deg_to_rad(_config.min_pitch), deg_to_rad(_config.max_pitch))

	var view := Basis.from_euler(Vector3(pitch, yaw, 0.0))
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

	camera.global_transform = Transform3D(view, pivot + offset * _distance_ratio)
	_player.set_body_visible(offset.length() * _distance_ratio > HIDE_BODY_DISTANCE)


## How much of the offset (0..1) the camera can travel before hitting the world.
func _free_ratio(from: Vector3, offset: Vector3) -> float:
	_query.transform = Transform3D(Basis.IDENTITY, from)
	_query.motion = offset
	return get_world_3d().direct_space_state.cast_motion(_query)[0]
