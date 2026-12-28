class_name Swamp
extends Node3D
## Warm mud under green fog, in the middle of the snow. Alex is slow in it.

const SEED := 21
const CHECK := 0.2

@export var config: SwampConfig
@export var ground: TestGround
@export var player: Player
@export var reeds: PackedScene

var _left := 0.0


func _ready() -> void:
	position.y = ground.height_at(position.x, position.z)
	var chance := RandomNumberGenerator.new()
	chance.seed = SEED
	var mesh: Mesh = reeds.instantiate().find_children("*", "MeshInstance3D", true, false)[0].mesh
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = config.reed_count
	for i in config.reed_count:
		var way := Vector2.from_angle(chance.randf() * TAU) * config.radius * sqrt(chance.randf_range(0.02, 0.95))
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, chance.randf() * TAU).scaled(Vector3.ONE * chance.randf_range(0.8, 1.5)), Vector3(way.x, 0.0, way.y)))
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	add_child(shown)


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_left = CHECK
		player.ground_slows = config.slows if contains(player.global_position) else 1.0


func contains(at: Vector3) -> bool:
	var gap := at - global_position
	return Vector2(gap.x, gap.z).length() < config.radius * 0.88 and absf(gap.y) < 2.5
