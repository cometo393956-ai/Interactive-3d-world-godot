class_name Wind
extends Node
## Tells the plant shaders how hard the wind blows. It follows the snowfall:
## the heavier that is, the more the trees move.

const CALM_SPEED := 0.55
const STORM_SPEED := 1.5
# Glowing plants fade in and out over this many hours.
const DUSK := Vector2(17.5, 19.5)
const DAWN := Vector2(5.5, 7.0)

@export var config: ForestConfig
@export var clock: GameClock
@export var snowfall: Snowfall

## 0 still, 1 a storm.
var power := 0.0
## 0 by day, 1 at night.
var glow := 0.0

var _way := 0.0


func _process(delta: float) -> void:
	power = lerpf(config.wind.x, config.wind.y, clampf(inverse_lerp(0.4, 1.0, snowfall.amount_ratio), 0.0, 1.0))
	glow = maxf(smoothstep(DUSK.x, DUSK.y, clock.hour), 1.0 - smoothstep(DAWN.x, DAWN.y, clock.hour))
	# Adding up the way it blew keeps plants from jumping when it changes.
	_way += delta * lerpf(CALM_SPEED, STORM_SPEED, power)
	RenderingServer.global_shader_parameter_set("wind_time", _way)
	RenderingServer.global_shader_parameter_set("wind_power", power)
	RenderingServer.global_shader_parameter_set("night_glow", glow)
