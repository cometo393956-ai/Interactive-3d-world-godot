class_name MonsterBody
extends Node3D
## How a placeholder monster looks: walking legs, claws, glowing eyes, hit
## reactions and falling over. A real model replaces this in Milestone 6.

const STIFFNESS := 120.0
const DAMPING := 12.0
const HIT_PUSH := 4.0
const HEADSHOT_PUSH := 7.0
const FLASH_TIME := 0.14
const FALLEN_ANGLE := 1.5
const FALL_TIME := 0.45
const STRIDE := 2.6
const ARMS_REST := 0.35
const ARMS_RAISED := 2.7
const ARMS_DOWN := 0.5

@export var calm_eyes: Material
@export var angry_eyes: Material
@export var dust_scene: PackedScene

var _stride := 0.0
# Lean in radians toward local x and z.
var _lean := Vector2.ZERO
var _lean_speed := Vector2.ZERO
var _fallen := false
var _flash: StandardMaterial3D

@onready var _arms: Array[Node3D] = [$ArmLeft, $ArmRight]
@onready var _legs: Array[Node3D] = [$LegLeft, $LegRight]
@onready var _eyes: Node3D = $Eyes
@onready var _embers: CPUParticles3D = $Embers


func _ready() -> void:
	_flash = $Torso.material_overlay.duplicate()
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D"):
		if mesh.get_parent() != _eyes:
			mesh.material_overlay = _flash
	_set_arms(ARMS_REST)


func _physics_process(delta: float) -> void:
	if _fallen:
		return
	_lean_speed += (-STIFFNESS * _lean - DAMPING * _lean_speed) * delta
	_set_lean(_lean + _lean_speed * delta)


func show_mood(hunts: bool) -> void:
	for eye: MeshInstance3D in _eyes.get_children():
		eye.material_override = angry_eyes if hunts else calm_eyes
	_set_arms(ARMS_REST)


func show_burning(burning: bool) -> void:
	_embers.emitting = burning


func walk(speed: float, delta: float) -> void:
	_stride = fmod(_stride + speed * STRIDE * delta, TAU)
	var reach := 0.6 * clampf(speed / 3.0, 0.0, 1.0)
	_legs[0].rotation.x = sin(_stride) * reach
	_legs[1].rotation.x = -sin(_stride) * reach


## Claws go up during the windup, then come down fast.
func swing(time: float, windup: float, length: float) -> void:
	if time < windup:
		_set_arms(lerpf(ARMS_REST, ARMS_RAISED, ease(time / windup, 0.5)))
	else:
		var down := minf((time - windup) / 0.12, 1.0)
		var back := clampf((time - windup - 0.12) / (length - windup - 0.12), 0.0, 1.0)
		_set_arms(lerpf(lerpf(ARMS_RAISED, ARMS_DOWN, down), ARMS_REST, back))


func react(hit: Hit) -> void:
	_lean_speed += _toward(hit.direction) * (HEADSHOT_PUSH if hit.headshot else HIT_PUSH)
	_flash.albedo_color.a = 0.8
	create_tween().tween_property(_flash, "albedo_color:a", 0.0, FLASH_TIME)


func fall(hit: Hit) -> void:
	_fallen = true
	for hurtbox: Hurtbox in find_children("*", "Hurtbox"):
		hurtbox.set_deferred("collision_layer", 0)
	_eyes.hide()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(_set_lean, _lean, _toward(hit.direction) * FALLEN_ANGLE, FALL_TIME) \
			.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Splinters and snow where the claws hit the house.
func burst_dust(at: Vector3) -> void:
	var dust: Impact = dust_scene.instantiate()
	owner.get_parent().add_child(dust)
	dust.burst(at, global_basis.z.normalized())


func _set_arms(angle: float) -> void:
	for arm in _arms:
		arm.rotation.x = angle


func _set_lean(value: Vector2) -> void:
	_lean = value
	var angle := value.length()
	basis = Basis.IDENTITY if angle < 0.0001 else Basis(Vector3(value.y, 0.0, -value.x) / angle, angle)


## A world direction as a local lean.
func _toward(direction: Vector3) -> Vector2:
	var local := (get_parent() as Node3D).global_basis.inverse() * direction
	var flat := Vector2(local.x, local.z)
	return flat.normalized() if flat.length() > 0.01 else Vector2(0.0, 1.0)
