class_name TestGround
extends StaticBody3D
## Snowy hills with rocks, generated from GroundConfig. Forest plants them.

const BORDER_HEIGHT := 60.0
const BORDER_INSET := 3.0
# Rocks are drawn in square patches, so those out of view are skipped.
const PATCH := 40.0
const CHUNK := 50.0
# Trees keep this far from the middle of a rock.
const ROCK_GAP := 1.6
const ROCK_SIZES := Vector2(0.5, 1.6)
const ROCK_RADIUS := 0.5

@export var config: GroundConfig
@export var snow: Material
## Scenes whose meshes are the kinds of rock.
@export var rocks: Array[PackedScene] = []

var _noise := FastNoiseLite.new()
# x, z, radius and the radius where the hills begin; the villa comes first.
var _flats := PackedVector4Array()
var _flat_heights := PackedFloat32Array()
# Heights at the points of the grid, row by row.
var _heights := PackedFloat32Array()
var _side := 0
var _rng := RandomNumberGenerator.new()
var _snow_shape: CollisionShape3D
# Square of the land -> the rocks in it.
var _rocks: Dictionary[Vector2i, PackedVector2Array] = {}


func _ready() -> void:
	_noise.seed = config.world_seed
	_noise.frequency = config.hill_frequency
	_noise.fractal_octaves = 3
	_rng.seed = config.world_seed
	_note_flats()
	_build_ground()
	_build_border()
	_scatter_rocks()


## The height of the snow, exactly as it is drawn.
func height_at(x: float, z: float) -> float:
	var half := config.size * 0.5
	var across := clampf((x + half) / config.cell, 0.0, _side - 1.001)
	var along := clampf((z + half) / config.cell, 0.0, _side - 1.001)
	var column := int(across)
	var row := int(along)
	var i := row * _side + column
	across -= column
	along -= row
	# Each square is drawn as two triangles.
	if across + along <= 1.0:
		return _heights[i] + (_heights[i + 1] - _heights[i]) * across + (_heights[i + _side] - _heights[i]) * along
	var last := _heights[i + _side + 1]
	return last + (_heights[i + _side] - last) * (1.0 - across) + (_heights[i + 1] - last) * (1.0 - along)


## Where the hills lie, before the ground is built.
func _shape(x: float, z: float) -> float:
	var out := sqrt(x * x + z * z)
	var blend := smoothstep(config.flat_radius, config.blend_radius, out)
	var growth := 1.0 + (config.far_hills - 1.0) * smoothstep(config.far_from, config.far_until, out)
	var height := _noise.get_noise_2d(x, z) * config.hill_height * blend * growth
	for i in _flats.size():
		var flat := _flats[i]
		var gap_x := x - flat.x
		var gap_z := z - flat.y
		if absf(gap_x) < flat.w and absf(gap_z) < flat.w:
			height = lerpf(_flat_heights[i], height, smoothstep(flat.z, flat.w, sqrt(gap_x * gap_x + gap_z * gap_z)))
	return height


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
	var middle := Vector2i((spot / PATCH).floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			for rock in _rocks.get(middle + Vector2i(x, y), PackedVector2Array()):
				if rock.distance_squared_to(spot) < ROCK_GAP * ROCK_GAP:
					return true
	return false


## On one of the flat places kept free for something, or this close to it.
func is_on_flat(spot: Vector2, margin := 0.0) -> bool:
	for i in range(1, _flats.size()):
		if spot.distance_to(Vector2(_flats[i].x, _flats[i].y)) < _flats[i].z + margin:
			return true
	return false


func _note_flats() -> void:
	_flats.append(Vector4(config.villa_position.x, config.villa_position.y, config.villa_flat_radius, config.villa_blend_radius))
	_flats.append_array(config.flats)
	for i in _flats.size():
		var depth := config.flat_depths[i - 1] if i > 0 and i <= config.flat_depths.size() else 0.0
		_flat_heights.append(_noise.get_noise_2d(_flats[i].x, _flats[i].y) * config.hill_height - depth)


## All meshes of a model scene, in order.
static func meshes_in(scene: PackedScene) -> Array[Mesh]:
	var meshes: Array[Mesh] = []
	var root := scene.instantiate()
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		meshes.append(node.mesh)
	root.free()
	return meshes


func _build_ground() -> void:
	var half := config.size * 0.5
	_side = roundi(config.size / config.cell) + 1
	_heights.resize(_side * _side)
	for row in _side:
		for column in _side:
			_heights[row * _side + column] = _shape(column * config.cell - half, row * config.cell - half)
	var squares := roundi(CHUNK / config.cell)
	for z in range(0, _side - 1, squares):
		for x in range(0, _side - 1, squares):
			_draw_chunk(x, z, squares)

	# Physics wants a grid of one metre, so the whole shape is scaled up.
	var small := PackedFloat32Array()
	small.resize(_heights.size())
	for i in _heights.size():
		small[i] = _heights[i] / config.cell
	var shape := HeightMapShape3D.new()
	shape.map_width = _side
	shape.map_depth = _side
	shape.map_data = small
	_snow_shape = _add_shape(shape, Transform3D(Basis.from_scale(Vector3.ONE * config.cell), Vector3.ZERO))


## One square piece of the land, so that those out of view are not drawn.
func _draw_chunk(from_x: int, from_z: int, squares: int) -> void:
	var half := config.size * 0.5
	var wide := squares + 1
	var middle := Vector3((from_x + squares * 0.5) * config.cell - half, 0.0, (from_z + squares * 0.5) * config.cell - half)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	vertices.resize(wide * wide)
	normals.resize(wide * wide)
	for row in wide:
		for column in wide:
			var x := from_x + column
			var z := from_z + row
			var i := z * _side + x
			vertices[row * wide + column] = Vector3(x * config.cell - half, _heights[i], z * config.cell - half) - middle
			normals[row * wide + column] = Vector3(
					_heights[i - 1 if x > 0 else i] - _heights[i + 1 if x < _side - 1 else i], config.cell * 2.0,
					_heights[i - _side if z > 0 else i] - _heights[i + _side if z < _side - 1 else i]).normalized()
	for row in squares:
		for column in squares:
			var i := row * wide + column
			indices.append_array([i, i + 1, i + wide, i + 1, i + wide + 1, i + wide])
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
	instance.position = middle
	add_child(instance)


## Invisible walls so nobody walks off the land.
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
		var square := Vector2i((spot / PATCH).floor())
		var others: PackedVector2Array = _rocks.get(square, PackedVector2Array())
		others.append(spot)
		_rocks[square] = others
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
			or spot.distance_to(config.villa_position) < config.villa_flat_radius + 2.0 or is_on_flat(spot, 2.0)


func _add_shape(shape: Shape3D, at: Transform3D) -> CollisionShape3D:
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.transform = at
	add_child(collision)
	return collision
