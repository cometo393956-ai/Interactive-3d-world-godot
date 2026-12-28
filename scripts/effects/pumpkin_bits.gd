class_name PumpkinBits
extends Node3D
## Bits of pulp and seeds that fly out of a pumpkin and stay where they land.

const WORLD_MASK := 1
const GRAVITY := 9.8
const SPEED := 2.6
const MAX_FLIGHT := 3.0
# Every third bit is a seed.
const SEED_EVERY := 3

@export var most := 140

var landed := 0

# Of each flying bit: which one it is, its speed, its spin and its flight time.
var _flying: Array[Dictionary] = []
var _thrown := 0

@onready var _pulp: MultiMesh = $Pulp.multimesh.duplicate()
@onready var _seeds: MultiMesh = $Seeds.multimesh.duplicate()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	$Pulp.multimesh = _pulp
	$Seeds.multimesh = _seeds
	set_physics_process(false)


func throw(from: Vector3, towards: Vector3, amount: int, force: float) -> void:
	if _pulp.instance_count == 0:
		_pulp.instance_count = most
		_seeds.instance_count = most
		_pulp.visible_instance_count = 0
		_seeds.visible_instance_count = 0
	for i in amount:
		var kind := _seeds if i % SEED_EVERY == 0 else _pulp
		var index := kind.visible_instance_count
		if index >= most:
			break
		kind.visible_instance_count += 1
		var loose := Vector3(randfn(0.0, 0.5), randfn(0.2, 0.4), randfn(0.0, 0.5))
		var turn := Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU)
		var place := Transform3D(turn.scaled(Vector3.ONE * randf_range(0.5, 1.4)), from + loose * 0.08)
		kind.set_instance_transform(index, place)
		_flying.append({
			"kind": kind, "index": index, "place": place, "time": 0.0,
			"speed": (towards + loose) * SPEED * force * randf_range(0.5, 1.3),
			"spin": Vector3(randfn(0.0, 6.0), randfn(0.0, 6.0), randfn(0.0, 6.0)),
		})
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	for i in range(_flying.size() - 1, -1, -1):
		var bit := _flying[i]
		var place: Transform3D = bit.place
		bit.speed += Vector3.DOWN * GRAVITY * delta
		bit.time += delta
		var next: Vector3 = place.origin + bit.speed * delta
		var query := PhysicsRayQueryParameters3D.create(place.origin, next, WORLD_MASK)
		var result := space.intersect_ray(query)
		if not result.is_empty() and result.normal.y < 0.5:
			# Off a wall: slides down it.
			bit.speed = Vector3(result.normal.x, bit.speed.y, result.normal.z) * Vector3(0.3, 1.0, 0.3)
			next = place.origin
		var spin: Vector3 = bit.spin * delta
		place.basis = Basis.from_euler(spin) * place.basis
		place.origin = next
		if (not result.is_empty() and result.normal.y >= 0.5) or bit.time > MAX_FLIGHT:
			if not result.is_empty():
				place.origin = result.position + result.normal * 0.004
				var thickness := place.basis.get_scale().x
				place.basis = Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * thickness)
			landed += 1
			_flying.remove_at(i)
		bit.place = place
		(bit.kind as MultiMesh).set_instance_transform(bit.index, place)
	set_physics_process(not _flying.is_empty())
