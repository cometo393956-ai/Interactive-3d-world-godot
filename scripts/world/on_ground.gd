extends Node3D
## Sets something down on the snow where it stands.

@export var ground: TestGround


func _ready() -> void:
	position.y = ground.height_at(position.x, position.z)
