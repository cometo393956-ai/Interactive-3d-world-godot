class_name Forest
extends Node3D
## The woods: trees in groups with open ground and trails between them, and
## shrubs at their edges. Every shape is drawn in square patches of many
## plants at once, and the shaders move them. This script only says which
## plant was shaken, and when.

const PATCH := 50.0
const CELL := 3.0
const EDGE := 6.0
# Little firs beside the big ones. They have no trunk to walk into.
const YOUNG := Vector2(0.12, 0.34)
# A shrub is shaken again after one full swing (see wind.gdshaderinc).
const SWING := TAU / 12.0
const BRUSH_SPEED := 0.6
# Movers looked at per tick, so many monsters cost no more than a few.
const MOVERS_PER_TICK := 6
const SHOT_TREES := 3
const SHOT_RANGE := 90.0
const TWIST_GAP := 4.0
# From here to there the woods become more open.
const NEAR_WOODS := Vector2(130.0, 230.0)
# The largest `room` of any sort.
const MOST_ROOM := 6.0
# Trees keep this far from a flytrap, shrubs half of it.
const TRAP_ROOM := 4.0
# How far the view from a giant is kept open, and how far to each side.
const SIGHTS := Vector2(45.0, 9.0)
# Shrubs keep this far from a giant's trunk, over its roots.
const ROOT_ROOM := 4.0
# Branches reach this far into the view from trees beside it.
const CROWN_ROOM := 4.0
const FAR_UNTIL := 430.0
# Trees keep this far from the lake, the swamp and the caves.
const FLAT_ROOM := 3.0

@export var config: ForestConfig
@export var ground: TestGround
@export var villa: Villa
@export var player: Player
@export var pack: VillaMonsters
## The flytraps need room round them.
@export var traps: FlytrapConfig

@export_group("Sorts")
@export var firs: PlantConfig
@export var frost_trees: PlantConfig
@export var glow_trees: PlantConfig
@export var twisted_trees: PlantConfig
@export var shrubs: PlantConfig
@export var giants: PlantConfig
@export var climb_scene: PackedScene
@export var glow_scene: PackedScene

var trees: Array[Plant] = []
var bushes: Array[Plant] = []
var twisted: Array[Plant] = []
## The giants Alex can climb.
var climb_trees: Array[ClimbTree] = []
## Seconds since the start, for the shaders' shakes.
var now := 0.0

var _groups := FastNoiseLite.new()
var _species := FastNoiseLite.new()
var _bend := FastNoiseLite.new()
var _limit := 0.0
var _villa := Vector2.ZERO
# Square of the land -> the plants in it.
var _tree_cells: Dictionary[Vector2i, Array] = {}
# Of every group of plants: close by, far away or null, and where they change.
var _drawn: Array[Array] = []
var _bush_cells: Dictionary[Vector2i, Array] = {}
# [mesh, patch x, patch z] -> what grows there.
var _patches: Dictionary[Array, Array] = {}
# Square of the land -> the trunks in it.
var _solids: Dictionary[Vector2i, StaticBody3D] = {}
var _far_of: Dictionary[Mesh, Mesh] = {}
var _sort_of: Dictionary[Mesh, PlantConfig] = {}
var _next_mover := 0
var _snow_left := 3.0
var _creak_left := 3.0

@onready var _snow: BranchSnow = $BranchSnow
@onready var _creak: AudioStreamPlayer3D = $Creak
@onready var _rustle: AudioStreamPlayer3D = $Rustle


func _ready() -> void:
	add_to_group(Graphics.GROUP)
	_limit = ground.config.size * 0.5 - EDGE
	_villa = ground.config.villa_position
	_set_noise(_groups, 11, 1.0 / config.group_distance, 2)
	_set_noise(_species, 12, 0.4 / config.group_distance, 1)
	_set_noise(_bend, 13, 0.03, 1)
	_grow_giants()
	_grow_special()
	_grow_trees()
	_grow_shrubs()
	_draw_all()
	for square in _solids:
		add_child(_solids[square])
	for tree in climb_trees:
		tree.struck.connect(func(_grip: float) -> void: player.jolt(config.hit_jolt))
	player.gun.fired.connect(_on_shot)


func _process(delta: float) -> void:
	now += delta
	RenderingServer.global_shader_parameter_set("plant_clock", now)
	_snow_left -= delta
	if _snow_left <= 0.0:
		_snow_left = randf_range(config.snow_pause.x, config.snow_pause.y)
		_let_snow_fall()
	_creak_left -= delta
	if _creak_left <= 0.0:
		_creak_left = randf_range(config.creak_pause.x, config.creak_pause.y)
		_creak_one()


func _physics_process(_delta: float) -> void:
	var movers: Array[Node3D] = [player]
	movers.append_array(pack.living())
	_brush(player, player.velocity)
	for i in mini(MOVERS_PER_TICK, movers.size()):
		_next_mover = (_next_mover + 1) % movers.size()
		var mover: CharacterBody3D = movers[_next_mover]
		_brush(mover, mover.velocity)


## How deep in a group of trees a place is: 0 or less is open ground.
func density_at(spot: Vector2) -> float:
	return _groups.get_noise_2dv(spot) * 1.6 + 0.5 - lerpf(config.openness, config.far_openness, smoothstep(NEAR_WOODS.x, NEAR_WOODS.y, spot.length()))


## Metres to the middle of the closest trail.
func trail_gap(spot: Vector2) -> float:
	# Bent sideways, so the trails do not run dead straight.
	var bent := spot + Vector2(_bend.get_noise_2dv(spot), _bend.get_noise_2d(spot.y + 300.0, spot.x)) * 14.0
	var gap := INF
	for trail in config.trails:
		for i in trail.size() - 1:
			gap = minf(gap, bent.distance_to(Geometry2D.get_closest_point_to_segment(bent, trail[i], trail[i + 1])))
	return gap


## Between the balcony and the villa, or on the way there.
func is_in_view(spot: Vector2) -> bool:
	if config.open_view.has_point(spot):
		return true
	var way := _villa.normalized()
	var along := spot.dot(way)
	var end := _villa.length() + config.villa_half_width
	if along < 0.0 or along > end:
		return false
	var half := maxf(config.lane_width * 0.5, config.villa_half_width * along / _villa.length()) + CROWN_ROOM
	return absf(spot.dot(way.orthogonal())) < half


## Bends a tree that way and shakes snow out of it.
func shake_tree(tree: Plant, way: Vector3, strength: float, bits: Vector2i) -> void:
	tree.shake(Vector2(way.x, way.z).normalized(), strength, now)
	_snow.drop(tree, bits)


## Snow thrown off by something that moves.
func puff_snow(at: Vector3) -> void:
	_snow.burst(at, 14, 16, 0.6)


func _grow_giants() -> void:
	var mesh := _meshes_of(giants)[0]
	for place in config.giants:
		var foot := Vector2(place.x, place.y)
		# He sits across the branch. It points away from the villa, so that
		# its leaves do not hide the walls.
		var branch := (Vector2(place.z, place.w) - foot).normalized().orthogonal()
		if branch.dot(_villa - foot) > 0.0:
			branch = -branch
		var turn := atan2(-branch.y, branch.x)
		var plant := _plant(giants, mesh, foot, 1.0, turn)
		_make_solid(plant)
		var tree: ClimbTree = climb_scene.instantiate()
		tree.setup(self, plant, player, turn)
		add_child(tree)
		climb_trees.append(tree)


func _grow_special() -> void:
	var chance := _chance(20)
	var kinds := _meshes_of(glow_trees)
	for i in config.glow_trees.size():
		var spot := config.glow_trees[i]
		var plant := _plant(glow_trees, kinds[i % kinds.size()], spot, chance.randf_range(glow_trees.sizes.x, glow_trees.sizes.y), chance.randf() * TAU)
		_make_solid(plant)
		var light: GlowTree = glow_scene.instantiate()
		light.position = plant.position
		light.setup(player, config.glow_light, plant.size)
		add_child(light)
	kinds = _meshes_of(twisted_trees)
	# Around the villa's walls, but not in front of them.
	for i in 400:
		if twisted.size() >= config.twisted_trees:
			break
		var spot := _villa + Vector2.from_angle(chance.randf() * TAU) * chance.randf_range(29.0, 41.0)
		if is_in_view(spot) or not _is_on_land(spot) or not _is_outside_villa(spot, 3.5) or _is_by_trap(spot, TRAP_ROOM) or _is_crowded(spot, TWIST_GAP):
			continue
		var plant := _plant(twisted_trees, kinds[i % kinds.size()], spot, chance.randf_range(twisted_trees.sizes.x, twisted_trees.sizes.y), chance.randf() * TAU)
		_make_solid(plant)
		twisted.append(plant)


func _grow_trees() -> void:
	var chance := _chance(21)
	var fir_kinds := _meshes_of(firs)
	var frost_kinds := _meshes_of(frost_trees)
	for i in config.tree_tries:
		var spot := Vector2(chance.randf_range(-_limit, _limit), chance.randf_range(-_limit, _limit))
		var depth := density_at(spot)
		var luck := chance.randf()
		var draw := chance.randf()
		var other := chance.randf()
		var turn := chance.randf() * TAU
		var kind := chance.randi()
		if depth < 0.0 or luck > smoothstep(0.0, 0.22, depth) or not _may_stand(spot):
			continue
		var likes_frost := _species.get_noise_2dv(spot) > 0.08
		var is_frost := likes_frost != (other < config.mixed_share)
		var sort := frost_trees if is_frost else firs
		# The tall ones stand deep inside, the small ones at the edge.
		var share := clampf(draw * 0.55 + smoothstep(0.0, 0.4, depth) * 0.6 - 0.1, 0.0, 1.0)
		var size := lerpf(sort.sizes.x, sort.sizes.y, share)
		if _is_crowded(spot, config.tree_gap * maxf(size, 0.8) * (1.35 if is_frost else 1.0)):
			continue
		var kinds := frost_kinds if is_frost else fir_kinds
		_make_solid(_plant(sort, kinds[kind % kinds.size()], spot, size, turn))
	for tree in trees.duplicate():
		var foot := Vector2(tree.position.x, tree.position.z)
		if tree.sort != firs or density_at(foot) > 0.3:
			continue
		for i in chance.randi_range(0, config.young_trees):
			var spot := foot + Vector2.from_angle(chance.randf() * TAU) * chance.randf_range(1.5, 4.5)
			if _may_stand(spot):
				_draw_later(firs, fir_kinds[chance.randi() % fir_kinds.size()], spot, chance.randf_range(YOUNG.x, YOUNG.y), chance.randf() * TAU)


## Clumps of the same shrub, mostly where a group of trees begins.
func _grow_shrubs() -> void:
	var chance := _chance(22)
	var kinds := _meshes_of(shrubs)
	for i in config.shrub_clumps * 4:
		if bushes.size() >= config.shrub_clumps * (config.shrubs_per_clump.x + config.shrubs_per_clump.y) / 2:
			break
		var middle := Vector2(chance.randf_range(-_limit, _limit), chance.randf_range(-_limit, _limit))
		var depth := density_at(middle)
		if depth < -0.12 and chance.randf() > 0.06:
			continue
		var kind := kinds[chance.randi() % kinds.size()]
		for j in chance.randi_range(config.shrubs_per_clump.x, config.shrubs_per_clump.y):
			var spot := middle + Vector2.from_angle(chance.randf() * TAU) * 2.8 * sqrt(chance.randf())
			var size := lerpf(shrubs.sizes.x, shrubs.sizes.y, chance.randf() ** 1.6)
			var turn := chance.randf() * TAU
			var mesh := kind if chance.randf() < 0.75 else kinds[chance.randi() % kinds.size()]
			if is_in_view(spot):
				size = minf(size, 0.7)
			if spot.length() < config.shrub_clear_radius or not _is_on_land(spot) or not _is_outside_villa(spot, 1.5) \
					or trail_gap(spot) < config.trail_width * 0.4 or _is_on_roots(spot) or _is_by_trap(spot, TRAP_ROOM * 0.5) \
					or _is_clearing(spot):
				continue
			var plant := _draw_later(shrubs, mesh, spot, size, turn, ground.slope_at(spot))
			bushes.append(plant)
			_bush_cells.get_or_add(_cell_of(spot), []).append(plant)


func _may_stand(spot: Vector2) -> bool:
	return _is_on_land(spot) and spot.length() > config.clear_radius and not is_in_view(spot) \
			and trail_gap(spot) > config.trail_width * 0.5 and _is_outside_villa(spot, 4.0) \
			and not ground.is_taken(spot) and not _is_in_sights(spot) and not _is_by_trap(spot, TRAP_ROOM) \
			and not _is_clearing(spot)


## In front of Alex when he sits in one of the giants.
func _is_in_sights(spot: Vector2) -> bool:
	for place in config.giants:
		var foot := Vector2(place.x, place.y)
		var way := (Vector2(place.z, place.w) - foot).normalized()
		var along := (spot - foot).dot(way)
		if along > 0.0 and along < SIGHTS.x and absf((spot - foot).dot(way.orthogonal())) < minf(along * 0.4 + 2.0, SIGHTS.y):
			return true
	return false


func _is_by_trap(spot: Vector2, gap: float) -> bool:
	for place in traps.places:
		if place.distance_to(spot) < gap:
			return true
	return false


func _is_clearing(spot: Vector2) -> bool:
	return ground.is_on_flat(spot, FLAT_ROOM) or config.clearings.any(func(place: Vector3) -> bool: return Vector2(place.x, place.y).distance_to(spot) < place.z)


func _is_on_roots(spot: Vector2) -> bool:
	return climb_trees.any(func(tree: ClimbTree) -> bool:
		return Vector2(tree.position.x, tree.position.z).distance_to(spot) < ROOT_ROOM)


## This far outside the villa's walls, or farther.
func _is_outside_villa(spot: Vector2, margin: float) -> bool:
	var local := villa.to_local(Vector3(spot.x, villa.global_position.y, spot.y))
	return not villa.grounds.grow(margin).has_point(Vector2(local.x, local.z))


func _is_on_land(spot: Vector2) -> bool:
	return absf(spot.x) < _limit and absf(spot.y) < _limit


func _is_crowded(spot: Vector2, gap: float) -> bool:
	var reach := ceili((gap + MOST_ROOM) / CELL)
	var middle := _cell_of(spot)
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			for tree: Plant in _tree_cells.get(middle + Vector2i(x, y), []):
				if Vector2(tree.position.x, tree.position.z).distance_to(spot) < gap + tree.sort.room:
					return true
	return false


func _plant(sort: PlantConfig, mesh: Mesh, spot: Vector2, size: float, turn: float) -> Plant:
	var plant := _draw_later(sort, mesh, spot, size, turn)
	trees.append(plant)
	_tree_cells.get_or_add(_cell_of(spot), []).append(plant)
	return plant


func _make_solid(plant: Plant) -> void:
	var trunk := CylinderShape3D.new()
	trunk.radius = plant.sort.trunk_radius * plant.size
	trunk.height = plant.sort.trunk_height * maxf(plant.size, 1.0)
	var shape := CollisionShape3D.new()
	shape.shape = trunk
	shape.position = plant.position + Vector3.UP * trunk.height * 0.5
	# Each square of the woods is a body of its own: a single one would be
	# worked out anew with every tree.
	var square := Vector2i(floori(plant.position.x / PATCH), floori(plant.position.z / PATCH))
	if not _solids.has(square):
		_solids[square] = StaticBody3D.new()
	_solids[square].add_child(shape)


func _draw_later(sort: PlantConfig, mesh: Mesh, spot: Vector2, size: float, turn: float, up := Vector3.UP) -> Plant:
	var plant := Plant.new()
	plant.sort = sort
	plant.size = size
	plant.position = Vector3(spot.x, ground.height_at(spot.x, spot.y), spot.y)
	var stance := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, turn)
	var patch := [mesh, floori(spot.x / PATCH), floori(spot.y / PATCH)]
	_patches.get_or_add(patch, []).append([plant, Transform3D(stance.scaled(Vector3.ONE * size), plant.position)])
	return plant


func _draw_all() -> void:
	for patch in _patches:
		var mesh: Mesh = patch[0]
		var sort := _sort_of[mesh]
		var near := _draw(mesh, _patches[patch])
		var far: MultiMeshInstance3D = null
		if mesh in _far_of:
			far = _draw(_far_of[mesh], _patches[patch])
			far.visibility_range_end = FAR_UNTIL # The haze hides the rest.
			far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # Too far to see.
		_drawn.append([near, far, sort.near_until])
	_patches.clear()
	use_graphics(Graphics.level())


func use_graphics(level: GraphicsConfig) -> void:
	for group in _drawn:
		var until: float = group[2] * level.forest_reach
		group[0].visibility_range_end = until
		if group[1] != null:
			group[1].visibility_range_begin = until


func _draw(mesh: Mesh, places: Array) -> MultiMeshInstance3D:
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.use_custom_data = true
	group.mesh = mesh
	group.instance_count = places.size()
	for i in places.size():
		var plant: Plant = places[i][0]
		plant.drawn.append(group)
		plant.index = i
		group.set_instance_transform(i, places[i][1])
		group.set_instance_custom_data(i, Color(0, 0, 0, 0))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = group
	add_child(instance)
	return instance


## Someone walks here: the shrubs he touches shake.
func _brush(mover: Node3D, velocity: Vector3) -> void:
	var way := Vector2(velocity.x, velocity.z)
	var speed := way.length()
	if speed < BRUSH_SPEED:
		return
	var foot := mover.global_position
	var spot := Vector2(foot.x, foot.z)
	var middle := _cell_of(spot)
	for x in range(-1, 2):
		for y in range(-1, 2):
			for bush: Plant in _bush_cells.get(middle + Vector2i(x, y), []):
				if now - bush.shaken_at < SWING:
					continue
				var gap := Vector2(bush.position.x, bush.position.z) - spot
				if gap.length() > config.shrub_radius * bush.size + 0.3 or absf(bush.position.y - foot.y) > 1.5:
					continue
				var away := (way / speed + gap.normalized() * 0.7).normalized()
				bush.shake(away, config.brush_shake * clampf(speed / 5.0, 0.4, 1.2), now)
				_snow.kick(bush.position + Vector3.UP * 0.5 * bush.size, Vector3(away.x, 0.0, away.y), 3, 3, 0.5)
				if not _rustle.playing:
					_rustle.global_position = bush.position
					_rustle.play()


## Shakes snow out of the first trees a shot goes through.
func _on_shot(end: Vector3, _normal: Vector3, _hit: bool) -> void:
	var from := player.eye_position()
	var way := (end - from).normalized()
	# A little farther, so that the trunk it stopped in counts.
	var to := end + way * 0.5
	var hit: Array[Array] = []
	var own := player.climber.tree
	for tree in _along(from, to):
		var along := tree.crossing(from, to)
		if along >= 0.0 and not (own != null and tree.position == own.position):
			hit.append([along, tree])
	hit.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in mini(hit.size(), SHOT_TREES):
		var tree: Plant = hit[i][1]
		var side := Vector2(way.x, way.z).normalized()
		tree.shake(side, config.shot_shake, now)
		if tree.sort != twisted_trees:
			_snow.drop(tree, config.shot_bits if tree.sort != shrubs else config.fall_bits / 2)


## Every plant close to this line, up to SHOT_RANGE along it.
func _along(from: Vector3, to: Vector3) -> Array[Plant]:
	var found: Array[Plant] = []
	var seen := {}
	var way := Vector2(to.x - from.x, to.z - from.z)
	var length := minf(way.length(), SHOT_RANGE)
	for i in ceili(length / CELL) + 1:
		var middle := _cell_of(Vector2(from.x, from.z) + way.normalized() * minf(i * CELL, length))
		for x in range(-1, 2):
			for y in range(-1, 2):
				var cell := middle + Vector2i(x, y)
				if not seen.has(cell):
					seen[cell] = true
					found.append_array(_tree_cells.get(cell, []))
					found.append_array(_bush_cells.get(cell, []))
	return found


func _let_snow_fall() -> void:
	var tree := _near_view(_around(player.global_position, config.snow_range), config.snow_range)
	if tree != null and tree.sort != twisted_trees:
		tree.shake(Vector2.from_angle(randf() * TAU), 0.12, now)
		_snow.drop(tree, config.fall_bits)


## One of the twisted trees groans and turns.
func _creak_one() -> void:
	var tree := _near_view(twisted, config.creak_range)
	if tree != null:
		tree.shake(Vector2.from_angle(randf() * TAU), 0.35, now)
		_creak.global_position = tree.position + Vector3.UP * 2.0
		_creak.play()


func _around(at: Vector3, reach: float) -> Array[Plant]:
	var found: Array[Plant] = []
	var middle := _cell_of(Vector2(at.x, at.z))
	var cells := ceili(reach / CELL)
	for x in range(-cells, cells + 1):
		for y in range(-cells, cells + 1):
			found.append_array(_tree_cells.get(middle + Vector2i(x, y), []))
	return found


## Any plant this close to Alex. Null when there is none.
func _near_view(plants: Array[Plant], reach: float) -> Plant:
	var close := plants.filter(func(plant: Plant) -> bool:
		return plant.position.distance_squared_to(player.global_position) < reach * reach)
	return null if close.is_empty() else close.pick_random()


func _meshes_of(sort: PlantConfig) -> Array[Mesh]:
	var meshes := TestGround.meshes_in(sort.models)
	var far: Array[Mesh] = []
	if sort.far_models != null:
		far = TestGround.meshes_in(sort.far_models)
	for i in meshes.size():
		_sort_of[meshes[i]] = sort
		if not far.is_empty():
			_far_of[meshes[i]] = far[i]
	return meshes


func _cell_of(spot: Vector2) -> Vector2i:
	return Vector2i(floori(spot.x / CELL), floori(spot.y / CELL))


func _chance(number: int) -> RandomNumberGenerator:
	var chance := RandomNumberGenerator.new()
	chance.seed = ground.config.world_seed + number
	return chance


func _set_noise(noise: FastNoiseLite, number: int, frequency: float, octaves: int) -> void:
	noise.seed = ground.config.world_seed + number
	noise.frequency = frequency
	noise.fractal_octaves = octaves
