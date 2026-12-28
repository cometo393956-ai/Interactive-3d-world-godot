class_name Target
extends Node3D
## Practice dummy: rocks when hit, burns, falls over at zero health and
## stands up again.

const STIFFNESS := 90.0
const DAMPING := 7.0
const HIT_PUSH := 3.0
const HEADSHOT_PUSH := 5.0
const FLASH_TIME := 0.14
const FALLEN_ANGLE := 1.45
const FALL_TIME := 0.35
const RISE_TIME := 0.5

@export var config: TargetConfig

## Set by TargetRange so a sliding target follows the snow.
var ground: TestGround

var _start: Vector3
var _slide := 0.0
var _slide_direction := 1.0
# Lean in radians toward world x and z.
var _lean := Vector2.ZERO
var _lean_speed := Vector2.ZERO
var _fallen := false
var _flash_material: StandardMaterial3D

@onready var health: Health = $Health
@onready var _pivot: Node3D = $Pivot
@onready var _embers: CPUParticles3D = $Pivot/Embers
@onready var _solid_shape: CollisionShape3D = $Solid/Shape


func _ready() -> void:
	_start = position
	health.setup(config.max_health)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	health.burning_changed.connect(func(burning: bool) -> void: _embers.emitting = burning)
	_flash_material = $Pivot/Body.material_overlay.duplicate()
	for mesh: MeshInstance3D in _pivot.find_children("*", "MeshInstance3D"):
		mesh.material_overlay = _flash_material


func _physics_process(delta: float) -> void:
	if _fallen:
		return
	if config.move_distance > 0.0:
		_move(delta)
	# A damped spring brings the dummy upright after each hit.
	_lean_speed += (-STIFFNESS * _lean - DAMPING * _lean_speed) * delta
	_set_lean(_lean + _lean_speed * delta)


func _move(delta: float) -> void:
	_slide += _slide_direction * config.move_speed * delta
	if absf(_slide) >= config.move_distance:
		_slide = clampf(_slide, -config.move_distance, config.move_distance)
		_slide_direction = -_slide_direction
	position = _start + basis.x * _slide
	if ground != null:
		position.y = ground.height_at(global_position.x, global_position.z)


func _on_damaged(hit: Hit) -> void:
	var push := HEADSHOT_PUSH if hit.headshot else HIT_PUSH
	_lean_speed += _flat(hit.direction) * push
	_flash_material.albedo_color.a = 0.8
	create_tween().tween_property(_flash_material, "albedo_color:a", 0.0, FLASH_TIME)


func _on_died(hit: Hit) -> void:
	_fallen = true
	_solid_shape.set_deferred("disabled", true)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(_set_lean, _lean, _flat(hit.direction) * FALLEN_ANGLE, FALL_TIME) \
			.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_interval(config.reset_time)
	tween.tween_method(_set_lean, _flat(hit.direction) * FALLEN_ANGLE, Vector2.ZERO, RISE_TIME) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_stand_up)


func _stand_up() -> void:
	_fallen = false
	_lean_speed = Vector2.ZERO
	_solid_shape.disabled = false
	health.revive()


func _set_lean(value: Vector2) -> void:
	_lean = value
	var angle := value.length()
	if angle < 0.0001:
		_pivot.global_basis = global_basis
		return
	var axis := Vector3(value.y, 0.0, -value.x) / angle
	_pivot.global_basis = Basis(axis, angle) * global_basis


func _flat(direction: Vector3) -> Vector2:
	var flat := Vector2(direction.x, direction.z)
	return flat.normalized() if flat.length() > 0.01 else Vector2(0.0, 1.0)
