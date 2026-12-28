class_name HungerBar
extends HealthBar
## How full Alex is. It blinks once he gets hungry.

const BLINKS_PER_SECOND := 1.5
const WARNING := Color(1.0, 0.35, 0.2)

@export var player: Player

var _time := 0.0
var _calm := Color.WHITE


func _ready() -> void:
	super()
	_calm = color


func _process(delta: float) -> void:
	_time += delta
	var is_blinking := player.hunger.is_low() and fmod(_time * BLINKS_PER_SECOND, 1.0) < 0.5
	color = WARNING if is_blinking else _calm
	modulate.a = 0.55 if is_blinking else 1.0
	super(delta)


func _is_ready() -> bool:
	return player != null


func _share() -> float:
	return player.hunger.fullness


func _words() -> String:
	return "Starving! Eat something" if player.hunger.is_empty() else "%s   %d%%" % [title, ceili(player.hunger.fullness * 100.0)]


func _flashes() -> bool:
	return false
