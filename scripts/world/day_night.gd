class_name DayNight
extends Node3D
## Moves the sun and moon and colours the sky, fog and windows by the clock.

# The sky itself changes slowly, so it is not redrawn every frame.
const SKY_INTERVAL := 0.25
const SUN_YAW := 0.7
const MIN_LIGHT := 0.001

@export var config: SkyConfig
@export var clock: GameClock
@export var environment: WorldEnvironment
@export var snowfall: Snowfall
@export var window_glass: StandardMaterial3D
@export var villa_fog: LowFog
@export var weather: Weather

## The cave or the rooms Alex is in. Null under the open sky.
var indoors: DenConfig:
	set(value):
		indoors = value
		_sky_left = 0.0
		snowfall.visible = value == null
		_air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if value != null else Environment.AMBIENT_SOURCE_SKY
		_air.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if value != null else Environment.REFLECTION_SOURCE_BG
		_air.ambient_light_color = value.ambient if value != null else _open_ambient

var _sky_left := 0.0
# Share of the snowflakes that the graphics setting allows.
var _flakes := 1.0

@onready var _sun: DirectionalLight3D = $Sun
@onready var _moon: DirectionalLight3D = $Moon
@onready var _sun_reach := _sun.directional_shadow_max_distance
@onready var _moon_reach := _moon.directional_shadow_max_distance
@onready var _moon_color := _moon.light_color
@onready var _air: Environment = environment.environment
@onready var _open_ambient := _air.ambient_light_color
@onready var _sky: ProceduralSkyMaterial = _air.sky.sky_material


func _ready() -> void:
	add_to_group(Graphics.GROUP)
	use_graphics(Graphics.level())
	clock.phase_changed.connect(func(_phase: GameClock.Phase) -> void: _sky_left = 0.0)


func _process(delta: float) -> void:
	_place_lights()
	_sky_left -= delta
	if _sky_left <= 0.0:
		_sky_left = SKY_INTERVAL
		_colour_air()


func use_graphics(level: GraphicsConfig) -> void:
	Graphics.dress(_air, level)
	_flakes = level.snowflakes
	_sun.directional_shadow_max_distance = _sun_reach * level.shadow_reach
	_moon.directional_shadow_max_distance = _moon_reach * level.shadow_reach
	_sky_left = 0.0


## The colour of the air far away.
func air_color() -> Color:
	return _air.fog_light_color


func _place_lights() -> void:
	if indoors != null:
		_sun.hide()
		_moon.hide()
		return
	var hour := clock.hour
	var day_length := config.sunset - config.sunrise
	var sun_way := (hour - config.sunrise) / day_length
	var moon_way := fposmod(hour - config.sunset, 24.0) / (24.0 - day_length)
	_place(_sun, sun_way, config.sun_height, config.sun_energy.sample(hour))
	_place(_moon, moon_way, config.moon_height, config.moon_energy.sample(hour))
	_sun.light_color = config.sun_color.sample(hour / 24.0)
	_moon.light_color = _moon_color.lerp(weather.config.moon_color, weather.blood())


## way: 0 rising, 0.5 highest, 1 setting.
func _place(light: DirectionalLight3D, way: float, height: float, energy: float) -> void:
	light.visible = energy > MIN_LIGHT and way > 0.0 and way < 1.0
	if not light.visible:
		return
	light.light_energy = energy
	light.rotation = Vector3(-deg_to_rad(height) * sin(way * PI), SUN_YAW + (way - 0.5) * PI * 0.8, 0.0)


func _colour_air() -> void:
	if indoors != null:
		_air.ambient_light_energy = indoors.ambient_energy
		_air.fog_light_color = indoors.haze
		_air.fog_density = indoors.haze_density
		_air.volumetric_fog_density = indoors.haze_density
		return
	var hour := clock.hour
	var top := config.sky_top.sample(hour / 24.0)
	var horizon := config.sky_horizon.sample(hour / 24.0)
	top = top.lerp(weather.config.sky_color, weather.blood())
	horizon = horizon.lerp(weather.config.horizon_color, weather.blood())
	_sky.sky_top_color = top
	_sky.sky_horizon_color = horizon
	_sky.ground_horizon_color = horizon
	_sky.ground_bottom_color = horizon.lerp(top, 0.4)
	_air.ambient_light_energy = config.ambient_energy.sample(hour)
	var air := horizon.lerp(weather.config.air_color, weather.thickness())
	_air.fog_light_color = air
	_air.fog_density = config.haze_density.sample(hour) + weather.haze()
	_air.volumetric_fog_density = config.fog_density.sample(hour)
	villa_fog.set_thickness(config.villa_fog.sample(hour), _air.ambient_light_energy * horizon.get_luminance())
	window_glass.emission_energy_multiplier = config.window_glow.sample(hour)
	snowfall.set_air_color(air)
	snowfall.amount_ratio = lerpf(config.snowfall.sample(hour), 1.0, weather.storm()) * _flakes
	snowfall.blow(weather.config.storm_wind * weather.storm())
