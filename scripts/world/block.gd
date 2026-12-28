@tool
class_name Block
extends PlaceholderPiece
## A solid box centred on its origin.

@export var size := Vector3.ONE:
	set(value):
		size = value
		_queue_rebuild()


func _build() -> void:
	_add_box(Vector3.ZERO, size, material)
