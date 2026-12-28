class_name Impact
extends Node3D
## Sparks and a short glow where a shot lands.

@export var light_time := 0.15

@onready var _sparks: CPUParticles3D = $Sparks
@onready var _light: OmniLight3D = $Light


func burst(at: Vector3, normal: Vector3) -> void:
	global_position = at + normal * 0.03
	_sparks.direction = normal
	_sparks.emitting = true
	create_tween().tween_property(_light, "light_energy", 0.0, light_time)
	await _sparks.finished
	queue_free()


## Another colour than the embers it has by itself.
func tint(color: Color, look: Material) -> void:
	_light.light_color = color
	_sparks.material_override = look
