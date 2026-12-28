class_name CloudBorder
extends Node3D
## Banks of cloud all around the land. Alex can walk into them, but they
## drain his health until he turns back.

const SEED := 9
const WALL_GAP := 5.0

@export var config: BorderConfig
@export var ground: TestGround
@export var player: Player
@export var day_night: DayNight

## 0 outside, 1 deep in the cloud.
var depth := 0.0

@onready var _banks: MultiMeshInstance3D = $Banks
@onready var _look: ShaderMaterial = _banks.multimesh.mesh.surface_get_material(0)


func _ready() -> void:
	var chance := RandomNumberGenerator.new()
	chance.seed = SEED
	var half := ground.config.size * 0.5
	var spots: Array[Transform3D] = []
	for row in config.rows:
		var out := half - config.width + row * config.row_gap
		var along := -half
		while along < half:
			for side in 4:
				var place := Vector2(along + chance.randf_range(-4.0, 4.0), out + chance.randf_range(-3.0, 3.0)).rotated(side * PI * 0.5)
				var big := chance.randf_range(config.sizes.x, config.sizes.y)
				var low := ground.height_at(clampf(place.x, -half, half), clampf(place.y, -half, half))
				spots.append(Transform3D(Basis.from_scale(Vector3(big, big * 0.62, big)), Vector3(place.x, low + big * 0.2, place.y)))
			along += config.sizes.x * 0.62
	_banks.multimesh.instance_count = spots.size()
	for i in spots.size():
		_banks.multimesh.set_instance_transform(i, spots[i])
	_build_walls(half - WALL_GAP)


## Where the land ends nobody gets any further.
func _build_walls(out: float) -> void:
	var walls := StaticBody3D.new()
	for side in 4:
		var wall := WorldBoundaryShape3D.new()
		wall.plane = Plane(Vector3.FORWARD.rotated(Vector3.UP, side * PI * 0.5), -out)
		var shape := CollisionShape3D.new()
		shape.shape = wall
		walls.add_child(shape)
	add_child(walls)


func _physics_process(delta: float) -> void:
	var at := player.global_position
	var out := maxf(absf(at.x), absf(at.z)) - (ground.config.size * 0.5 - config.width)
	depth = clampf(out / config.width, 0.0, 1.0) if at.y < ground.config.size * 0.2 else 0.0
	if depth > 0.0 and not player.is_dead():
		player.drain(lerpf(config.drain.x, config.drain.y, depth) * delta)


func _process(_delta: float) -> void:
	_look.set_shader_parameter("color", day_night.air_color().lerp(Color.WHITE, config.whiteness * day_night.air_color().get_luminance()))
