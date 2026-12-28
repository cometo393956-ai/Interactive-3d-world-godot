class_name Interactor
extends Node
## Finds the closest thing Alex can use, and uses it when he asks to.

## Null when nothing is in reach.
var target: Interactable:
	get:
		return target if is_instance_valid(target) else null

@onready var _player: Player = owner


func _physics_process(_delta: float) -> void:
	target = null if _player.is_dead() or _player.climber.is_moving() else _find()
	if _player.input.take_interact() and target != null and target.is_usable:
		target.used.emit()


func _find() -> Interactable:
	var best: Interactable = null
	var best_distance := INF
	for thing: Interactable in get_tree().get_nodes_in_group(Interactable.GROUP):
		var distance := thing.distance_from(_player.global_position)
		if thing.prompt != "" and distance < best_distance:
			best = thing
			best_distance = distance
	return best
