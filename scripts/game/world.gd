class_name World
extends Node3D
## The world Alex plays in. It puts everything back as it was in the morning
## when he carries on or tries again, and remembers every new morning.

@onready var _player: Player = $Player
@onready var _house: House = $House


func _ready() -> void:
	if Game.morning.is_empty():
		# Once everything is in place.
		keep_morning.call_deferred()
		return
	Game.restore_morning(saved_nodes())
	_player.wake_up_at(_house.bed.global_position)


func saved_nodes() -> Array[Node]:
	return get_tree().get_nodes_in_group(Progress.SAVED)


func keep_morning() -> void:
	Game.save_morning(saved_nodes())
