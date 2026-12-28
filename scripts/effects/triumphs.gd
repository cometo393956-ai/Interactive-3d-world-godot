class_name Triumphs
extends Node3D
## Light and sparks where something dies by Alex's hand, and around him when
## he rises a level.

const CHEST := 1.1

@export var player: Player
@export var kill_scene: PackedScene
@export var level_scene: PackedScene


func _ready() -> void:
	player.gun.kill_landed.connect(_show_kill)
	player.progress.levelled_up.connect(_show_level)


func _show_kill(hit: Hit) -> void:
	var at := hit.position
	if is_instance_valid(hit.victim): # It may have walked on while it burned.
		at = hit.victim.global_position + Vector3.UP * CHEST
	_burst(kill_scene, self, at)


func _show_level(_level: int) -> void:
	_burst(level_scene, player, player.global_position)


func _burst(scene: PackedScene, holder: Node, at: Vector3) -> void:
	var burst: Impact = scene.instantiate()
	holder.add_child(burst)
	burst.burst(at, Vector3.UP)
