@tool
class_name Stairs
extends PlaceholderPiece
## Steps that climb toward local -Z from the origin. Collision is a smooth ramp.

@export var width := 1.2:
	set(value):
		width = value
		_queue_rebuild()
@export var rise := 3.0:
	set(value):
		rise = value
		_queue_rebuild()
@export var run := 4.2:
	set(value):
		run = value
		_queue_rebuild()
@export var steps := 15:
	set(value):
		steps = maxi(value, 1)
		_queue_rebuild()


func _build() -> void:
	var depth := run / steps
	for i in steps:
		var top := rise * (i + 1) / steps
		_add_box(Vector3(0.0, top * 0.5, -depth * (i + 0.5)), Vector3(width, top, depth), material, false)
	var half := width * 0.5
	var ramp := ConvexPolygonShape3D.new()
	ramp.points = PackedVector3Array([
		Vector3(-half, 0, 0), Vector3(half, 0, 0),
		Vector3(-half, 0, -run), Vector3(half, 0, -run),
		Vector3(-half, rise, -run), Vector3(half, rise, -run),
	])
	_add_shape(ramp)
