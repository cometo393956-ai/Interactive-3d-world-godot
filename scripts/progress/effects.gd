class_name Effects
extends Node
## Bonuses from food that wear off. Eating the same thing again starts its
## time over.

enum Kind { NONE, HEALING, SPEED, DAMAGE }

const NAMES: Dictionary[Kind, String] = {
	Kind.HEALING: "Slow healing", Kind.SPEED: "Faster running", Kind.DAMAGE: "Stronger shots"}

@export var config: EffectConfig

var _left: Dictionary[int, float] = {}

@onready var _player: Player = owner


func _physics_process(delta: float) -> void:
	if has(Kind.HEALING) and not _player.hunger.is_empty():
		_player.health.heal(config.healing * delta)
	for kind in _left.keys():
		_left[kind] -= delta
		if _left[kind] <= 0.0:
			_left.erase(kind)


func begin(kind: Kind, seconds: float) -> void:
	if kind != Kind.NONE:
		_left[kind] = seconds


func has(kind: Kind) -> bool:
	return _left.has(kind)


func seconds_left(kind: Kind) -> float:
	return _left.get(kind, 0.0)


func speed_scale() -> float:
	return config.speed if has(Kind.SPEED) else 1.0


func damage_scale() -> float:
	return config.damage if has(Kind.DAMAGE) else 1.0


func clear() -> void:
	_left.clear()


## One line for the screen, such as "Slow healing 1:20".
func text() -> String:
	var parts: Array[String] = []
	for kind in _left:
		var left := ceili(_left[kind])
		@warning_ignore("integer_division")
		parts.append("%s %d:%02d" % [NAMES[kind], left / 60, left % 60])
	return "    ".join(parts)
