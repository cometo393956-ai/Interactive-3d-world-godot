class_name TargetRange
extends Node3D
## Sets its targets down on the snow, wherever they are placed in the editor.

@export var ground: TestGround


func _ready() -> void:
	for target: Target in get_children():
		var spot := target.global_position
		target.global_position.y = ground.height_at(spot.x, spot.z)
		target.ground = ground
