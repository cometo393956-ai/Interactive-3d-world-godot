class_name Tracer
extends MeshInstance3D
## A streak of fire from the muzzle to where the shot landed.

const LIFE := 0.09


func shoot(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 0.05:
		queue_free()
		return
	var up := Vector3.RIGHT if absf((to - from).normalized().y) > 0.99 else Vector3.UP
	look_at_from_position((from + to) * 0.5, to, up)
	scale = Vector3(1.0, 1.0, length)
	var tween := create_tween()
	tween.tween_property(self, "transparency", 1.0, LIFE)
	tween.tween_callback(queue_free)
