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
# 0 just switched to this gun, 1 fully up.
var _raise := 1.0
var _models: Dictionary[StringName, Node3D] = {}
var _sway := Vector2.ZERO
var _last_view := Vector2.ZERO

@onready var _rig: CameraRig = $"../.."
@onready var _player: Player = owner


func _ready() -> void:
	var hands := arms.instantiate()
	add_child(hands)
	_bring_to_front(hands)
	_show_gun(gun.config)
	gun.switched.connect(_show_gun)
	gun.shot_done.connect(func(_hit: bool) -> void: _kick = gun.config.model_kick)


func _process(delta: float) -> void:
	var raised := _rig.aim_blend
	visible = raised > 0.4 and not _player.is_scoped()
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
	_raise = move_toward(_raise, 1.0, delta / Gun.SWITCH_TIME)
	position = LOWERED.lerp(REST, smoothstep(0.4, 1.0, raised) * smoothstep(0.0, 1.0, _raise))
	position += Vector3(_sway.x, -_sway.y - dip * 0.1, _kick)
	rotation = Vector3(_kick * KICK_TILT - dip * RELOAD_TILT * 0.4, 0.0, dip * RELOAD_TILT)


## Each gun's model is built once and then only shown or hidden.
func _show_gun(config: GunConfig) -> void:
	if not _models.has(config.id):
		var model: Node3D = config.model.instantiate()
		add_child(model)
		_bring_to_front(model)
		_models[config.id] = model
	for id in _models:
		_models[id].visible = id == config.id
	muzzle = _models[config.id].get_node("Muzzle")
	_raise = 0.0


func _bring_to_front(model: Node) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		_draw_in_front(mesh)


## Stops the gun from poking into walls when Alex stands close to them.
func _draw_in_front(mesh: MeshInstance3D) -> void:
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in mesh.mesh.get_surface_count():
		var material: BaseMaterial3D = mesh.mesh.surface_get_material(i).duplicate()
		material.use_z_clip_scale = true
		material.z_clip_scale = 0.2
		mesh.set_surface_override_material(i, material)
