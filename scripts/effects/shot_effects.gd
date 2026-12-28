class_name ShotEffects
extends Node3D
## Muzzle flash, tracer and impact of each shot, starting at whichever gun
## model is on screen: the first-person one or the one in Alex's hand.

const FLASH_TIME := 0.05
const ARC_STEPS := 6
const ARC_WIDTH := 0.22
const AIM_LIGHT := 3.0
# Dimmer in third person, where the snow under the gun is in full view.
const HIP_LIGHT := 0.8

@export var gun: Gun
@export var view_model: ViewModel
@export var hand_gun: HandGun
@export var tracer_scene: PackedScene
@export var impact_scene: PackedScene
@export var blast_scene: PackedScene

var _flash_left := 0.0
# In the colour of the gun.
var _tracer_look := StandardMaterial3D.new()
var _spark_look := StandardMaterial3D.new()

@onready var _player: Player = owner
@onready var _flash: Node3D = $Flash
@onready var _light: OmniLight3D = $Flash/Light


func _ready() -> void:
	_flash.hide()
	gun.fired.connect(_on_fired)
	gun.switched.connect(_take_color)
	gun.arced.connect(_show_arc)
	gun.blasted.connect(_show_blast)
	_take_color(gun.config)


func _process(delta: float) -> void:
	_flash_left -= delta
	_flash.visible = _flash_left > 0.0


func _on_fired(end: Vector3, normal: Vector3, hit_something: bool) -> void:
	var muzzle := view_model.muzzle if _player.is_aiming else hand_gun.muzzle
	if _flash.get_parent() != muzzle:
		_flash.reparent(muzzle, false)
	_light.light_color = gun.config.color
	_light.light_energy = AIM_LIGHT if _player.is_aiming else HIP_LIGHT
	_flash.rotation.z = randf() * TAU
	_flash.reset_physics_interpolation()
	_flash_left = FLASH_TIME

	var world := _player.get_parent()
	var tracer: Tracer = tracer_scene.instantiate()
	world.add_child(tracer)
	tracer.material_override = _tracer_look
	tracer.shoot(muzzle.global_position, end)
	if hit_something:
		var impact: Impact = impact_scene.instantiate()
		world.add_child(impact)
		impact.tint(gun.config.color, _spark_look)
		impact.burst(end, normal)


## Lightning: a jagged row of short streaks.
func _show_arc(from: Vector3, to: Vector3) -> void:
	var at := from
	for i in ARC_STEPS:
		var next := from.lerp(to, (i + 1.0) / ARC_STEPS)
		if i < ARC_STEPS - 1:
			next += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * ARC_WIDTH
		var streak: Tracer = tracer_scene.instantiate()
		_player.get_parent().add_child(streak)
		streak.material_override = _tracer_look
		streak.shoot(at, next)
		at = next


func _show_blast(at: Vector3, radius: float) -> void:
	var blast: Impact = blast_scene.instantiate()
	_player.get_parent().add_child(blast)
	blast.scale = Vector3.ONE * radius / 4.0
	blast.burst(at, Vector3.UP)
	_player.jolt(clampf(1.0 - at.distance_to(_player.global_position) / (radius * 5.0), 0.0, 1.0) * 3.0)


func _take_color(config: GunConfig) -> void:
	_tracer_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tracer_look.albedo_color = Color(config.color.lerp(Color.WHITE, 0.25) * 2.2, 0.85)
	_spark_look.albedo_color = config.color
	_spark_look.emission_enabled = true
	_spark_look.emission = config.color
	_spark_look.emission_energy_multiplier = 1.8
	_flash.get_node("Glow").material_override = _spark_look
