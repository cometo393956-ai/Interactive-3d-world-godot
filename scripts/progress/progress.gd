class_name Progress
extends Node
## Alex's level, experience and coins.

signal xp_gained(amount: int)
signal levelled_up(level: int)
signal coins_changed(coins: int, change: int)

const SAVED := &"saved"

@export var config: ProgressConfig

var level := 1
## Towards the next level.
var xp := 0
var coins := 0

@onready var _player: Player = owner


func _ready() -> void:
	add_to_group(SAVED)
	coins = config.start_coins


func top_level() -> int:
	return config.xp_for_next.size() + 1


## XP between this level and the next. 0 at the highest level.
func xp_needed() -> int:
	return config.xp_for_next[level - 1] if level < top_level() else 0


func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	xp_gained.emit(amount)
	xp += amount
	while level < top_level() and xp >= xp_needed():
		xp -= xp_needed()
		_rise()
	if level == top_level():
		xp = 0


## For testing: straight to the next level.
func add_level() -> void:
	if level < top_level():
		xp = 0
		_rise()


func add_coins(amount: int) -> void:
	coins += amount
	coins_changed.emit(coins, amount)


## Pays if he can. False when he has too few coins.
func pay(amount: int) -> bool:
	if coins < amount:
		return false
	add_coins(-amount)
	return true


func max_health() -> float:
	return _player.config.max_health + config.health_per_level * (level - 1)


func damage_scale() -> float:
	return 1.0 + config.damage_per_level * (level - 1)


func save_key() -> String:
	return "progress"


func to_save() -> Dictionary:
	return {"level": level, "xp": xp, "coins": coins}


func from_save(data: Dictionary) -> void:
	level = int(data.level)
	xp = int(data.xp)
	coins = int(data.coins)
	coins_changed.emit(coins, 0)


func _rise() -> void:
	level += 1
	var health := _player.health
	var gained := max_health() - health.max_health
	if gained > 0.0: # Tests may have given him more.
		health.max_health += gained
		health.heal(gained)
	levelled_up.emit(level)
