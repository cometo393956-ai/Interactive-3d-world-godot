class_name TestGround
extends StaticBody3D
## Snowy hills with rocks, generated from GroundConfig. Forest plants them.

const BORDER_HEIGHT := 60.0
const BORDER_INSET := 3.0
# Rocks are drawn in square patches, so those out of view are skipped.
const PATCH := 40.0
# Trees keep this far from the middle of a rock.
const ROCK_GAP := 1.6
const ROCK_SIZES := Vector2(0.5, 1.6)
const ROCK_RADIUS := 0.5

@export var config: GroundConfig
@export var snow: Material
## Scenes whose meshes are the kinds of rock.
@export var rocks: Array[PackedScene] = []

var _noise := FastNoiseLite.new()
var _villa_height := 0.0
var _rng := RandomNumberGenerator.new()
var _snow_shape: CollisionShape3D
var _rocks := PackedVector2Array()


func _ready() -> void:
	_noise.seed = config.world_seed
	_noise.frequency = config.hill_frequency
	_noise.fractal_octaves = 3
	_rng.seed = config.world_seed
	_villa_height = _noise.get_noise_2dv(config.villa_position) * config.hill_height
	_build_ground()
	_build_border()
	_scatter_rocks()


func height_at(x: float, z: float) -> float:
	var blend := smoothstep(config.flat_radius, config.blend_radius, Vector2(x, z).length())
	var hills := _noise.get_noise_2d(x, z) * config.hill_height * blend
	var villa_gap := Vector2(x, z).distance_to(config.villa_position)
	return lerpf(_villa_height, hills, smoothstep(config.villa_flat_radius, config.villa_blend_radius, villa_gap))


## The hills themselves, not a tree, a rock or the border.
func is_snow_shape(shape_index: int) -> bool:
	return shape_owner_get_owner(shape_find_owner(shape_index)) == _snow_shape


## Which way is straight up from the snow here.
func slope_at(spot: Vector2) -> Vector3:
	var across := height_at(spot.x - 0.5, spot.y) - height_at(spot.x + 0.5, spot.y)
	var along := height_at(spot.x, spot.y - 0.5) - height_at(spot.x, spot.y + 0.5)
	return Vector3(across, 1.0, along).normalized()


## A rock lies here.
func is_taken(spot: Vector2) -> bool:
	for rock in _rocks:
		if rock.distance_squared_to(spot) < ROCK_GAP * ROCK_GAP:
			return true
	return false


## All meshes of a model scene, in order.
static func meshes_in(scene: PackedScene) -> Array[Mesh]:
	var meshes: Array[Mesh] = []
	var root := scene.instantiate()
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		meshes.append(node.mesh)
	root.free()
	return meshes


func _build_ground() -> void:
	var side := config.size + 1
	var half := config.size * 0.5
	var heights := PackedFloat32Array()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for row in side:
		for column in side:
			var x := column - half
			var z := row - half
			var y := height_at(x, z)
			heights.append(y)
			vertices.append(Vector3(x, y, z))
			normals.append(Vector3(
				height_at(x - 1, z) - height_at(x + 1, z), 2.0,
				height_at(x, z - 1) - height_at(x, z + 1)).normalized())
	for row in config.size:
		for column in config.size:
			var i := row * side + column
			indices.append_array([i, i + 1, i + side, i + 1, i + side + 1, i + side])

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, snow)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	add_child(instance)

	var shape := HeightMapShape3D.new()
	shape.map_width = side
	shape.map_depth = side
	shape.map_data = heights
	_snow_shape = _add_shape(shape, Transform3D.IDENTITY)


## Invisible walls so nobody walks off the test ground.
func _build_border() -> void:
	var edge := config.size * 0.5 - BORDER_INSET
	for normal: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var shape := BoxShape3D.new()
		shape.size = Vector3(1, BORDER_HEIGHT, config.size) if normal.x != 0.0 else Vector3(config.size, BORDER_HEIGHT, 1)
		_add_shape(shape, Transform3D(Basis.IDENTITY, normal * edge))


func _scatter_rocks() -> void:
	var kinds: Array[Mesh] = []
	for scene in rocks:
		kinds.append_array(meshes_in(scene))
	# (kind, patch x, patch z) -> where that kind lies in that patch.
	var patches: Dictionary[Vector3i, Array] = {}
	var limit := config.size * 0.5 - BORDER_INSET * 2.0
	for i in config.rock_count:
		var spot := Vector2.ZERO
		while _is_kept_clear(spot):
			spot = Vector2(_rng.randf_range(-limit, limit), _rng.randf_range(-limit, limit))
		_rocks.append(spot)
		var size := _rng.randf_range(ROCK_SIZES.x, ROCK_SIZES.y)
		var turn := Basis(Vector3.UP, _rng.randf() * TAU)
		var origin := Vector3(spot.x, height_at(spot.x, spot.y), spot.y)
		var patch := Vector3i(i % kinds.size(), floori(spot.x / PATCH), floori(spot.y / PATCH))
		patches.get_or_add(patch, []).append(Transform3D(turn.scaled(Vector3.ONE * size), origin))
		# Physics shapes must not be scaled, so each size gets its own copy.
		var shape := SphereShape3D.new()
		shape.radius = ROCK_RADIUS * size
		_add_shape(shape, Transform3D(turn, origin + Vector3.UP * 0.1 * size))
	for patch in patches:
		_draw_all(kinds[patch.x], patches[patch])


func _draw_all(mesh: Mesh, places: Array) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = places.size()
	for i in places.size():
		multimesh.set_instance_transform(i, places[i])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	add_child(instance)


func _is_kept_clear(spot: Vector2) -> bool:
	return spot.length() < config.clear_radius or config.clear_strip.has_point(spot) \
			or spot.distance_to(config.villa_position) < config.villa_flat_radius + 2.0


func _add_shape(shape: Shape3D, at: Transform3D) -> CollisionShape3D:
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.transform = at
	add_child(collision)
	return collision
