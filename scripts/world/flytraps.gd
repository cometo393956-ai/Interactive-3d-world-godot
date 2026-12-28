class_name Flytraps
extends Node3D
## Plants the giant flytraps where the config says.

@export var config: FlytrapConfig
@export var trap_scene: PackedScene
@export var ground: TestGround
@export var forest: Forest
@export var player: Player

var traps: Array[Flytrap] = []


func _ready() -> void:
	var chance := RandomNumberGenerator.new()
	chance.seed = ground.config.world_seed + 30
	for place in config.places:
		var trap: Flytrap = trap_scene.instantiate()
		trap.position = Vector3(place.x, ground.height_at(place.x, place.y), place.y)
		trap.setup(config, forest, player, chance.randf_range(config.sizes.x, config.sizes.y), chance.randf() * TAU)
		add_child(trap)
		traps.append(trap)
