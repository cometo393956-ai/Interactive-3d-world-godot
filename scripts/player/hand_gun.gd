class_name HandGun
extends Node3D
## The gun Alex carries in third person. It hangs at his side and comes up
## toward the crosshair while he fires from the hip.

const RAISED_HEIGHT := 1.25
const RAISE_SPEED := 25.0
const KICK_RECOVERY := 14.0

var muzzle: Node3D

var _raised := 0.0
var _kick := 0.0

@onready var _player: Player = owner
@onready var _rest := position
@onready var _rest_turn := quaternion


func setup(gun: Gun) -> void:
	var model := gun.config.model.instantiate()
	add_child(model)
	muzzle = model.get_node("Muzzle")
	gun.fired.connect(func(_end: Vector3, _normal: Vector3, _hit: bool) -> void: _kick = gun.config.model_kick)


func _physics_process(delta: float) -> void:
	var target := 1.0 if _player.is_hip_firing else 0.0
	_raised = lerpf(_raised, target, 1.0 - exp(-RAISE_SPEED * delta))
	_kick *= exp(-KICK_RECOVERY * delta)
	var pitch := _player.view_pitch()
	quaternion = _rest_turn.slerp(Quaternion(Vector3.RIGHT, pitch), _raised)
	position = _rest.lerp(Vector3(_rest.x, RAISED_HEIGHT, _rest.z), _raised) + quaternion * Vector3(0.0, 0.0, _kick)
