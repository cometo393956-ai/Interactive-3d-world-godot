class_name Snowfall
extends GPUParticles3D
## Falling snow that stays around the camera. The Shelter child is a height
## map of the world: flakes under a roof are hidden.

const BRIGHTNESS := 0.4


@onready var _flake: StandardMaterial3D = draw_pass_1.surface_get_material(0)


## The flakes are unlit, so they are given the colour of the air around them.
func set_air_color(air: Color) -> void:
	_flake.albedo_color = Color(air.lerp(Color.WHITE, BRIGHTNESS), _flake.albedo_color.a)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		global_position = camera.global_position
