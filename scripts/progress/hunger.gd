class_name Hunger
extends Node
## How full Alex is. With an empty bar he no longer heals by himself and
## slowly loses his health.

@export var config: ProgressConfig

## 1 full, 0 starving.
var fullness := 1.0

@onready var _player: Player = owner


func _ready() -> void:
	add_to_group(Progress.SAVED)


func _physics_process(delta: float) -> void:
	if _player.is_dead():
		return
	fullness = maxf(fullness - delta / (config.hunger_minutes * 60.0), 0.0)
	if is_empty():
		_player.health.lose(_player.health.max_health * config.starve_per_second * delta)


func is_empty() -> bool:
	return fullness <= 0.0


func is_low() -> bool:
	return fullness < config.hungry_below


func eat(share: float) -> void:
	fullness = minf(fullness + share, 1.0)


func sleep() -> void:
	fullness = maxf(fullness - config.sleep_hunger, 0.0)


func save_key() -> String:
	return "hunger"


func to_save() -> Dictionary:
	return {"fullness": fullness}


func from_save(data: Dictionary) -> void:
	fullness = data.fullness
