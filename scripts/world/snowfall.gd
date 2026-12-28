class_name Snowfall
extends GPUParticles3D
## Falling snow that stays around the camera. The Shelter child is a height
## map of the world: flakes under a roof are hidden.

const BRIGHTNESS := 0.4
# How the flakes fall without wind.
const CALM := Vector3(0.63, -2.1, 0.2)
const BOX := Vector3(20, 10, 20)

var _wind := Vector3.ZERO

@onready var _flake: StandardMaterial3D = draw_pass_1.surface_get_material(0)


## The flakes are unlit, so they are given the colour of the air around them.
func set_air_color(air: Color) -> void:
	_flake.albedo_color = Color(air.lerp(Color.WHITE, BRIGHTNESS), _flake.albedo_color.a)


## Wind that carries the flakes along.
func blow(wind: Vector3) -> void:
	if wind.is_equal_approx(_wind):
		return
	_wind = wind
	var fall: ParticleProcessMaterial = process_material
	var way := CALM + wind
	fall.direction = way.normalized()
	fall.initial_velocity_min = way.length() * 0.75
	fall.initial_velocity_max = way.length() * 1.25
	# They start upwind, so that they pass the camera.
	fall.emission_shape_offset = Vector3(wind.x, 0.0, wind.z) * -lifetime * 0.4
	fall.emission_box_extents = BOX + Vector3(absf(wind.x), 0.0, absf(wind.z)) * 1.5


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		global_position = camera.global_position
