class_name Footprints
extends MultiMeshInstance3D
## Footprints in the snow, all drawn at once. Each one slowly fills up; the
## shader works that out from the time it was made.

const LIFT := 0.012

var count := 0

var _next := 0
var _life := 1.0
var _now := 0.0
var _births: PackedFloat32Array = []

@onready var _material: ShaderMaterial = multimesh.mesh.surface_get_material(0)


func setup(amount: int, life: float) -> void:
	multimesh = multimesh.duplicate()
	multimesh.instance_count = amount
	multimesh.visible_instance_count = 0
	_births.resize(amount)
	_life = life
	_material.set_shader_parameter("life", life)


func _process(delta: float) -> void:
	_now += delta
	_material.set_shader_parameter("now", _now)


## ahead: where the toes point.
func stamp(at: Vector3, normal: Vector3, ahead: Vector3, is_left: bool) -> void:
	var toes := ahead.slide(normal).normalized()
	var place := Transform3D(Basis(toes.cross(normal), normal, -toes), at + normal * LIFT)
	multimesh.set_instance_transform(_next, place)
	multimesh.set_instance_custom_data(_next, Color(_now, 1.0 if is_left else 0.0, randf_range(0.85, 1.0), 0.0))
	_births[_next] = _now
	_next = (_next + 1) % multimesh.instance_count
	count += 1
	multimesh.visible_instance_count = mini(count, multimesh.instance_count)


## How many can still be seen.
func visible_prints() -> int:
	var seen := 0
	for i in mini(count, _births.size()):
		if _now - _births[i] < _life:
			seen += 1
	return seen
