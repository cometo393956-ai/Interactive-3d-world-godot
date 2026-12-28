class_name ViewModel
extends Node3D
## The gun seen in first person: rises when aiming, kicks when fired, dips
## when reloading. Also starts the visible part of each shot.

const REST := Vector3(0.17, -0.17, -0.58)
const LOWERED := Vector3(0.22, -0.55, -0.3)
const KICK_RECOVERY := 14.0
const KICK_TILT := 1.6
const RELOAD_TILT := 0.9
const FLASH_TIME := 0.05
const SWAY := 0.0006
const MAX_SWAY := 0.03

@export var gun: Gun
@export var tracer_scene: PackedScene
@export var impact_scene: PackedScene

var _kick := 0.0
var _flash_left := 0.0
var _sway := Vector2.ZERO
var _last_view := Vector2.ZERO
var _muzzle: Node3D

@onready var _rig: CameraRig = $"../.."
@onready var _flash: Node3D = $Flash


func _ready() -> void:
	var model := gun.config.model.instantiate()
	add_child(model)
	_muzzle = model.get_node("Muzzle")
	_flash.reparent(_muzzle, false)
	_flash.hide()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
		_draw_in_front(mesh)
	gun.fired.connect(_on_fired)


func _process(delta: float) -> void:
	var raised := _rig.aim_blend
	visible = raised > 0.4
	_kick *= exp(-KICK_RECOVERY * delta)
	_flash_left -= delta
	_flash.visible = _flash_left > 0.0

	# Trail a little behind the view.
	var view := Vector2(_rig.yaw, _rig.pitch)
	var turned := Vector2(angle_difference(_last_view.x, view.x), view.y - _last_view.y)
	_last_view = view
	var pull := (turned / maxf(delta, 0.001) * SWAY * 10.0).limit_length(MAX_SWAY)
	_sway = _sway.lerp(pull, 1.0 - exp(-10.0 * delta))

	var dip := sin(gun.reload_progress() * PI) if gun.is_reloading() else 0.0
	position = LOWERED.lerp(REST, smoothstep(0.4, 1.0, raised))
	position += Vector3(_sway.x, -_sway.y - dip * 0.05, _kick)
	rotation = Vector3(_kick * KICK_TILT - dip * RELOAD_TILT * 0.4, 0.0, dip * RELOAD_TILT)


func _on_fired(end: Vector3, normal: Vector3, hit_something: bool) -> void:
	_kick = gun.config.model_kick
	_flash_left = FLASH_TIME
	_flash.rotation.z = randf() * TAU
	var world := gun.owner.get_parent()
	var tracer: Tracer = tracer_scene.instantiate()
	world.add_child(tracer)
	tracer.shoot(_muzzle.global_position, end)
	if hit_something:
		var impact: Impact = impact_scene.instantiate()
		world.add_child(impact)
		impact.burst(end, normal)


## Stops the gun from poking into walls when Alex stands close to them.
func _draw_in_front(mesh: MeshInstance3D) -> void:
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material: StandardMaterial3D = mesh.mesh.surface_get_material(0).duplicate()
	material.use_z_clip_scale = true
	material.z_clip_scale = 0.2
	mesh.material_override = material
