class_name GlowTree
extends Node3D
## The light of a tree with glowing leaves, and the sparks that drift from
## it at night. Far from Alex the sparks rest.

const SPARK_RANGE := 70.0
const CHECK := 0.5

var _player: Player
var _light_energy := 1.0
var _left := 0.0
var _wind: Wind

@onready var _light: OmniLight3D = $Light
@onready var _sparks: GPUParticles3D = $Sparks


func setup(player: Player, energy: float, size: float) -> void:
	_player = player
	_light_energy = energy
	scale = Vector3.ONE * size


func _ready() -> void:
	_wind = get_tree().get_first_node_in_group("wind")
	_left = randf() * CHECK


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left = CHECK
	var glow := _wind.glow
	_light.visible = glow > 0.01
	_light.light_energy = _light_energy * glow
	_sparks.emitting = glow > 0.3 and global_position.distance_to(_player.global_position) < SPARK_RANGE
