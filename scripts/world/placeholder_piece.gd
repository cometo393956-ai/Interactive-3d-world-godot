@tool
class_name PlaceholderPiece
extends StaticBody3D
## Base for box-built placeholder pieces. They rebuild themselves in the
## editor when their exported values change.

@export var material: Material:
	set(value):
		material = value
		_queue_rebuild()


func _ready() -> void:
	_rebuild()


func _queue_rebuild() -> void:
	if is_node_ready():
		_rebuild()


func _rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_build()


## Override: add meshes and collision here.
func _build() -> void:
	pass


func _add_box(center: Vector3, size: Vector3, box_material: Material, solid := true) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = box_material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = center
	add_child(instance)
	if solid:
		var shape := BoxShape3D.new()
		shape.size = size
		_add_shape(shape, center)


func _add_shape(shape: Shape3D, center := Vector3.ZERO) -> void:
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = center
	add_child(collision)
