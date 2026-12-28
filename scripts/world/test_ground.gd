class_name TestGround
extends StaticBody3D
## Snowy hills with fir trees and rocks, generated from GroundConfig.

const BORDER_HEIGHT := 60.0
const BORDER_INSET := 3.0
# Trees and rocks are drawn in square patches, so those out of view are skipped.
const PATCH := 60.0

@export var config: GroundConfig
@export var snow: Material
## Scenes whose meshes are the kinds of tree and of rock.
@export var trees: Array[PackedScene] = []
@export var rocks: Array[PackedScene] = []

var _noise := FastNoiseLite.new()
var _villa_height := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_noise.seed = config.world_seed
	_noise.frequency = config.hill_frequency
	_noise.fractal_octaves = 3
	_rng.seed = config.world_seed
	_villa_height = _noise.get_noise_2dv(config.villa_position) * config.hill_height
	_build_ground()
	_build_border()
	var tree_spots := _scatter(_meshes_in(trees), config.tree_count, Vector2(0.8, 1.5), _tree_shape(), 1.5)
	_grow_young_trees(tree_spots, _meshes_in(trees))
	_scatter(_meshes_in(rocks), config.rock_count, Vector2(0.5, 1.6), _rock_shape(), 0.1)


func height_at(x: float, z: float) -> float:
	var blend := smoothstep(config.flat_radius, config.blend_radius, Vector2(x, z).length())
	var hills := _noise.get_noise_2d(x, z) * config.hill_height * blend
	var villa_gap := Vector2(x, z).distance_to(config.villa_position)
	return lerpf(_villa_height, hills, smoothstep(config.villa_flat_radius, config.villa_blend_radius, villa_gap))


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
	_add_shape(shape, Transform3D.IDENTITY)


## Invisible walls so nobody walks off the test ground.
func _build_border() -> void:
	var edge := config.size * 0.5 - BORDER_INSET
	for normal: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var shape := BoxShape3D.new()
		shape.size = Vector3(1, BORDER_HEIGHT, config.size) if normal.x != 0.0 else Vector3(config.size, BORDER_HEIGHT, 1)
		_add_shape(shape, Transform3D(Basis.IDENTITY, normal * edge))


## Returns where everything was put.
func _scatter(meshes: Array[Mesh], count: int, scale_range: Vector2, shape: Shape3D, shape_height: float) -> PackedVector2Array:
	# (kind, patch x, patch z) -> where that kind stands in that patch.
	var patches: Dictionary[Vector3i, Array] = {}
	var spots := PackedVector2Array()
	var limit := config.size * 0.5 - BORDER_INSET * 2.0
	for i in count:
		var spot := Vector2.ZERO
		while _is_kept_clear(spot):
			spot = Vector2(_rng.randf_range(-limit, limit), _rng.randf_range(-limit, limit))
		spots.append(spot)
		var size := _rng.randf_range(scale_range.x, scale_range.y)
		var turn := Basis(Vector3.UP, _rng.randf() * TAU)
		var origin := Vector3(spot.x, height_at(spot.x, spot.y), spot.y)
		var patch := Vector3i(i % meshes.size(), floori(spot.x / PATCH), floori(spot.y / PATCH))
		patches.get_or_add(patch, []).append(Transform3D(turn.scaled(Vector3.ONE * size), origin))
		# Physics shapes must not be scaled, so each size gets its own copy.
		_add_shape(_scaled_shape(shape, size), Transform3D(turn, origin + Vector3.UP * shape_height * size))
	for patch in patches:
		_add_patch(meshes[patch.x], patches[patch])
	return spots


## Little firs round the big ones. They stop nobody.
func _grow_young_trees(tree_spots: PackedVector2Array, meshes: Array[Mesh]) -> void:
	# A chance of its own keeps the rocks where the seed always put them.
	var chance := RandomNumberGenerator.new()
	chance.seed = config.world_seed + 1
	var limit := config.size * 0.5 - BORDER_INSET
	var patches: Dictionary[Vector3i, Array] = {}
	for tree in tree_spots:
		for i in chance.randi_range(0, config.young_trees):
			var spot := tree + Vector2.from_angle(chance.randf() * TAU) * chance.randf_range(1.6, 5.0)
			var turn := Basis(Vector3.UP, chance.randf() * TAU)
			var size := chance.randf_range(0.12, 0.34)
			if _is_kept_clear(spot) or absf(spot.x) > limit or absf(spot.y) > limit:
				continue
			var patch := Vector3i(i % meshes.size(), floori(spot.x / PATCH), floori(spot.y / PATCH))
			var origin := Vector3(spot.x, height_at(spot.x, spot.y), spot.y)
			patches.get_or_add(patch, []).append(Transform3D(turn.scaled(Vector3.ONE * size), origin))
	for patch in patches:
		_add_patch(meshes[patch.x], patches[patch])


func _add_patch(mesh: Mesh, places: Array) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = places.size()
	for i in places.size():
		multimesh.set_instance_transform(i, places[i])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	add_child(instance)


func _meshes_in(scenes: Array[PackedScene]) -> Array[Mesh]:
	var meshes: Array[Mesh] = []
	for scene in scenes:
		var root := scene.instantiate()
		for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			meshes.append(node.mesh)
		root.free()
	return meshes


func _is_kept_clear(spot: Vector2) -> bool:
	return spot.length() < config.clear_radius or config.clear_strip.has_point(spot) \
			or spot.distance_to(config.villa_position) < config.villa_flat_radius + 2.0


func _scaled_shape(shape: Shape3D, factor: float) -> Shape3D:
	if shape is CylinderShape3D:
		var cylinder := CylinderShape3D.new()
		cylinder.radius = shape.radius * factor
		cylinder.height = shape.height * factor
		return cylinder
	var sphere := SphereShape3D.new()
	sphere.radius = shape.radius * factor
	return sphere


func _add_shape(shape: Shape3D, at: Transform3D) -> void:
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.transform = at
	add_child(collision)


func _tree_shape() -> Shape3D:
	var shape := CylinderShape3D.new()
	shape.radius = 0.25
	shape.height = 3.0
	return shape


func _rock_shape() -> Shape3D:
	var shape := SphereShape3D.new()
	shape.radius = 0.5
	return shape
