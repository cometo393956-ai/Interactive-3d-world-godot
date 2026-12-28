@tool
class_name Wall
extends PlaceholderPiece
## A wall along local X, standing on its origin, with door and window openings.

const GLASS_THICKNESS := 0.04

@export var length := 4.0:
	set(value):
		length = value
		_queue_rebuild()
@export var height := 2.8:
	set(value):
		height = value
		_queue_rebuild()
@export var thickness := 0.2:
	set(value):
		thickness = value
		_queue_rebuild()
## Holes measured from the wall's lower left corner, sorted left to right.
## A hole that starts at the floor is a door; any other gets glass.
@export var openings: Array[Rect2] = []:
	set(value):
		openings = value
		_queue_rebuild()
@export var glass: Material


func _build() -> void:
	var x := 0.0
	for hole in openings:
		_add_part(Rect2(x, 0.0, hole.position.x - x, height), material, thickness)
		_add_part(Rect2(hole.position.x, 0.0, hole.size.x, hole.position.y), material, thickness)
		_add_part(Rect2(hole.position.x, hole.end.y, hole.size.x, height - hole.end.y), material, thickness)
		if hole.position.y > 0.0:
			_add_part(hole, glass, GLASS_THICKNESS)
		x = hole.end.x
	_add_part(Rect2(x, 0.0, length - x, height), material, thickness)


func _add_part(rect: Rect2, part_material: Material, depth: float) -> void:
	if rect.size.x <= 0.001 or rect.size.y <= 0.001:
		return
	var center := rect.get_center()
	_add_box(Vector3(center.x - length * 0.5, center.y, 0.0), Vector3(rect.size.x, rect.size.y, depth), part_material)
