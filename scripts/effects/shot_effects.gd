class_name ShotEffects
extends Node3D
## Muzzle flash, tracer and impact of each shot, starting at whichever gun
## model is on screen: the first-person one or the one in Alex's hand.

const FLASH_TIME := 0.05
const AIM_LIGHT := 3.0
# Dimmer in third person, where the snow under the gun is in full view.
const HIP_LIGHT := 0.8

@export var gun: Gun
@export var view_model: ViewModel
@export var hand_gun: HandGun
@export var tracer_scene: PackedScene
@export var impact_scene: PackedScene

var _flash_left := 0.0

@onready var _player: Player = owner
@onready var _flash: Node3D = $Flash
@onready var _light: OmniLight3D = $Flash/Light


func _ready() -> void:
	_flash.hide()
	gun.fired.connect(_on_fired)


func _process(delta: float) -> void:
	_flash_left -= delta
	_flash.visible = _flash_left > 0.0


func _on_fired(end: Vector3, normal: Vector3, hit_something: bool) -> void:
	var muzzle := view_model.muzzle if _player.is_aiming else hand_gun.muzzle
	if _flash.get_parent() != muzzle:
		_flash.reparent(muzzle, false)
	_light.light_energy = AIM_LIGHT if _player.is_aiming else HIP_LIGHT
	_flash.rotation.z = randf() * TAU
	_flash.reset_physics_interpolation()
	_flash_left = FLASH_TIME

	var world := _player.get_parent()
	var tracer: Tracer = tracer_scene.instantiate()
	world.add_child(tracer)
	tracer.shoot(muzzle.global_position, end)
	if hit_something:
		var impact: Impact = impact_scene.instantiate()
		world.add_child(impact)
		impact.burst(end, normal)
