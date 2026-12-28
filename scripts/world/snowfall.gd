class_name Snowfall
extends GPUParticles3D
## Falling snow that stays around the camera. The Shelter child is a height
## map of the world: flakes under a roof are hidden.


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		global_position = camera.global_position
