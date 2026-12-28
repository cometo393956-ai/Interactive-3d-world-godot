class_name PumpkinPatch
extends Node3D
## The pumpkins around the house. Those at height 0 are set down on the snow.

const SINK := 0.03

@export var ground: TestGround


func _ready() -> void:
	for pumpkin: Pumpkin in get_children():
		if is_zero_approx(pumpkin.position.y):
			pumpkin.position.y = ground.height_at(pumpkin.global_position.x, pumpkin.global_position.z) - SINK
