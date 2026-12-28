class_name Den
extends Node3D
## A place away from the open land that Alex enters by a door or a mouth. It
## is built when he comes in and is gone when he leaves. It knows where one
## can walk, so its guards find their way.

signal guard_woke(guard: DenMonster)
signal guard_died(guard: DenMonster)

const LOOK_AHEAD := 0.45
const LAYER_WORLD := 1

var config: DenConfig
var player: Player
var exam: Exam
## Remembers what was taken.
var keeper: Dens
var guards: Array[DenMonster] = []
## Where Alex stands when he comes in, and where he looks.
var start := Transform3D.IDENTITY
var way_out: Interactable

var _open := AStarGrid2D.new()
var _luck := RandomNumberGenerator.new()


func build() -> void:
	_luck.seed = hash(config.id) + config.noise_seed
	_open.cell_size = Vector2.ONE
	_open.offset = Vector2(0.5, 0.5)
	_open.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_make()
	_close_pockets()
	_place_guards()


## Override: the walls and everything that stands in there.
func _make() -> void:
	pass


## Override: height of the floor at a local place.
func floor_at(_spot: Vector2) -> float:
	return 0.0


func is_open(at: Vector3) -> bool:
	return _is_free(_cell(at))


## The way for a guard, over the free squares.
func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var way := PackedVector3Array()
	var start_cell := _closest_free(_cell(from))
	var end_cell := _closest_free(_cell(to))
	if not _is_free(start_cell) or not _is_free(end_cell):
		return way
	for point in _open.get_point_path(start_cell, end_cell, true):
		way.append(to_global(Vector3(point.x, floor_at(point), point.y)))
	return way


## True when one can walk there in a straight line.
func is_clear(from: Vector3, to: Vector3) -> bool:
	var a := to_local(from)
	var b := to_local(to)
	var steps := ceili(Vector2(a.x - b.x, a.z - b.z).length() / LOOK_AHEAD)
	for i in steps + 1:
		var at := a.lerp(b, float(i) / maxi(steps, 1))
		if not _is_free(Vector2i(floori(at.x), floori(at.z))):
			return false
	return true


## A free place near this one.
func spot_near(at: Vector3, reach: float) -> Vector3:
	for i in 12:
		var way := Vector2.from_angle(randf() * TAU) * reach * sqrt(randf())
		var spot := at + Vector3(way.x, 0.0, way.y)
		if is_open(spot):
			return spot
	return at


## Free squares that nobody can walk to, such as behind a chest, count as rock.
## Otherwise a guard would look for a way into them and stop halfway.
func _close_pockets() -> void:
	var reached := {_closest_free(_cell(to_global(start.origin))): true}
	var edge: Array = reached.keys()
	while not edge.is_empty():
		var cell: Vector2i = edge.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			if _is_free(next) and not reached.has(next):
				reached[next] = true
				edge.append(next)
	var region := _open.region
	for x in range(region.position.x, region.end.x):
		for y in range(region.position.y, region.end.y):
			var cell := Vector2i(x, y)
			if _is_free(cell) and not reached.has(cell):
				_open.set_point_solid(cell)


func _cell(at: Vector3) -> Vector2i:
	var local := to_local(at)
	return Vector2i(floori(local.x), floori(local.z))


func _is_free(cell: Vector2i) -> bool:
	return _open.is_in_boundsv(cell) and not _open.is_point_solid(cell)


func _closest_free(cell: Vector2i) -> Vector2i:
	if _is_free(cell):
		return cell
	for ring in range(1, 5):
		var best := cell
		var best_gap := INF
		for x in range(-ring, ring + 1):
			for y in range(-ring, ring + 1):
				var other := cell + Vector2i(x, y)
				if _is_free(other) and other.distance_squared_to(cell) < best_gap:
					best = other
					best_gap = other.distance_squared_to(cell)
		if best_gap < INF:
			return best
	return cell


## Override: one local place for each guard.
func _guard_spots() -> Array[Vector2]:
	return []


func _place_guards() -> void:
	var spots := _guard_spots()
	for i in spots.size():
		var kind := config.guards[i]
		var key := "%s/guard%d" % [config.id, i]
		if keeper.is_beaten(key, kind.is_boss):
			continue
		var guard: DenMonster = kind.scene.instantiate()
		guard.config = kind
		guard.den = self
		guard.player = player
		guard.strength = keeper.strength()
		guard.position = Vector3(spots[i].x, floor_at(spots[i]) + 0.05, spots[i].y)
		guard.rotation.y = _luck.randf() * TAU
		guard.died.connect(func() -> void:
			guards.erase(guard)
			keeper.note(key)
			exam.reward(kind)
			guard_died.emit(guard))
		guard.woke.connect(func() -> void: guard_woke.emit(guard))
		add_child(guard)
		guards.append(guard)


## A model from a prop, at a local place, looking along `out`.
func _put(prop: DenProp, spot: Vector2, out: Vector2, height: float) -> Node3D:
	var thing: Node3D = prop.scene.instantiate()
	thing.position = Vector3(spot.x, height, spot.y)
	thing.rotation.y = atan2(out.x, out.y)
	thing.scale = Vector3.ONE * _luck.randf_range(prop.scale.x, prop.scale.y)
	add_child(thing)
	if prop.solid > 0.0:
		_block(spot, prop.solid * thing.scale.x)
	return thing


## Something solid that guards walk round.
func _block(spot: Vector2, radius: float, height := 2.0) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	var round_shape := CylinderShape3D.new()
	round_shape.radius = radius
	round_shape.height = height
	var shape := CollisionShape3D.new()
	shape.shape = round_shape
	body.add_child(shape)
	body.position = Vector3(spot.x, floor_at(spot) + height * 0.5, spot.y)
	add_child(body)
	var reach := ceili(radius + 0.5)
	var middle := Vector2i(floori(spot.x), floori(spot.y))
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			var cell := middle + Vector2i(x, y)
			if _open.is_in_boundsv(cell) and (Vector2(cell) + Vector2(0.5, 0.5)).distance_to(spot) < radius + 0.35:
				_open.set_point_solid(cell)


func _add_way_out(spot: Vector2, text: String) -> void:
	way_out = Interactable.new()
	way_out.radius = 2.4
	way_out.position = Vector3(spot.x, floor_at(spot), spot.y)
	add_child(way_out)
	way_out.prompt = text


func _add_chest(number: int, spot: Vector2, out: Vector2) -> void:
	var chest: Chest = config.chest_scene.instantiate()
	chest.setup(keeper, "%s/chest%d" % [config.id, number], _luck.randi_range(config.chest_coins.x, config.chest_coins.y))
	chest.position = Vector3(spot.x, floor_at(spot), spot.y)
	chest.rotation.y = atan2(out.x, out.y)
	add_child(chest)
	_block(spot, 0.5, 0.9)


func _add_gems(number: int, spot: Vector2, out: Vector2) -> void:
	var vein: GemVein = config.gem_scene.instantiate()
	vein.setup(keeper, "%s/gems%d" % [config.id, number])
	vein.position = Vector3(spot.x, floor_at(spot), spot.y)
	vein.rotation.y = atan2(out.x, out.y)
	add_child(vein)
	_block(spot, 0.55, 1.1)


func _add_page(number: int, at: Vector3) -> void:
	if keeper.has_page(number):
		return
	var page: LostPage = config.page_scene.instantiate()
	page.setup(keeper, number)
	page.position = at
	add_child(page)
