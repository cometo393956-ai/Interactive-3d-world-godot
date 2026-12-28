class_name ViewModel
extends Node3D
## The gun seen in first person: rises when aiming, kicks when fired, dips
## when reloading.

const REST := Vector3(0.13, -0.15, -0.42)
const LOWERED := Vector3(0.22, -0.55, -0.3)
const KICK_RECOVERY := 14.0
const KICK_TILT := 1.6
const RELOAD_TILT := 0.35
const SWAY := 0.0006
const MAX_SWAY := 0.03

@export var gun: Gun
## Alex's arms, modelled round the gun.
@export var arms: PackedScene

var muzzle: Node3D

var _kick := 0.0
var _sway := Vector2.ZERO
var _last_view := Vector2.ZERO

@onready var _rig: CameraRig = $"../.."
@onready var _player: Player = owner


func _ready() -> void:
	var model := gun.config.model.instantiate()
	add_child(model)
	muzzle = model.get_node("Muzzle")
	add_child(arms.instantiate())
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		_draw_in_front(mesh)
	gun.fired.connect(_on_fired)


func _process(delta: float) -> void:
	var raised := _rig.aim_blend
	visible = raised > 0.4
	_kick *= exp(-KICK_RECOVERY * delta)

	# Trail a little behind the view.
	var view := Vector2(_rig.yaw, _rig.pitch)
	var turned := Vector2(angle_difference(_last_view.x, view.x), view.y - _last_view.y)
	_last_view = view
	var pull := (turned / maxf(delta, 0.001) * SWAY * 10.0).limit_length(MAX_SWAY)
	if _player.is_perched():
		pull *= _player.config.tree_sway
	_sway = _sway.lerp(pull, 1.0 - exp(-10.0 * delta))

	var dip := sin(gun.reload_progress() * PI) if gun.is_reloading() else 0.0
	position = LOWERED.lerp(REST, smoothstep(0.4, 1.0, raised))
	position += Vector3(_sway.x, -_sway.y - dip * 0.1, _kick)
	rotation = Vector3(_kick * KICK_TILT - dip * RELOAD_TILT * 0.4, 0.0, dip * RELOAD_TILT)


func _on_fired(_end: Vector3, _normal: Vector3, _hit_something: bool) -> void:
	_kick = gun.config.model_kick


## Stops the gun from poking into walls when Alex stands close to them.
func _draw_in_front(mesh: MeshInstance3D) -> void:
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in mesh.mesh.get_surface_count():
		var material: BaseMaterial3D = mesh.mesh.surface_get_material(i).duplicate()
		material.use_z_clip_scale = true
		material.z_clip_scale = 0.2
		mesh.set_surface_override_material(i, material)
