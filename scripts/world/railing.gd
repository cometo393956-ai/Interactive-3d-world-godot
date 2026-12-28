@tool
class_name Railing
extends PlaceholderPiece
## A railing along local X, standing on its origin. Bodies are stopped, but
## it is on the "fence" layer, so shots and sight go between the bars.

const BAR_GAP := 0.3

@export var length := 4.0:
	set(value):
		length = value
		_queue_rebuild()
@export var height := 1.0:
	set(value):
		height = value
		_queue_rebuild()


func _build() -> void:
	_add_box(Vector3(0.0, height - 0.04, 0.0), Vector3(length, 0.08, 0.1), material, false)
	_add_box(Vector3(0.0, 0.1, 0.0), Vector3(length, 0.05, 0.05), material, false)
	var bars := maxi(roundi(length / BAR_GAP), 1)
	for i in bars + 1:
		_add_box(Vector3((float(i) / bars - 0.5) * length, height * 0.5, 0.0), Vector3(0.05, height, 0.05), material, false)
	var solid := BoxShape3D.new()
	solid.size = Vector3(length, height, 0.1)
	_add_shape(solid, Vector3(0.0, height * 0.5, 0.0))
