class_name Cave
extends Den
## A cave made from rooms and tunnels. Floor and roof are two sheets of rock
## that meet at the walls. Torches, stones and the like come from its config.

const STEP := 0.6
const MARGIN := 4.0
const EXIT_LENGTH := 6.0
const ROUGH := 1.5
# Share of its height a wall needs to lean in to become the roof.
const LEAN := 0.42
# This far inside the walls one can walk.
const WALK_ROOM := 0.8
const TRIES := 60

var _corner := Vector2.ZERO
var _wide := 0
var _long := 0
# At the points of a grid: how far inside the rock face, and the roof there.
var _depth := PackedFloat32Array()
var _roof := PackedFloat32Array()
var _bumps := FastNoiseLite.new()
# Start and end of every tunnel, with the one that leads out as the last.
var _ways: Array[PackedVector2Array] = []
var _taken: Array[Vector3] = [] # x, z, radius


func floor_at(spot: Vector2) -> float:
	return _bumps.get_noise_2dv(spot * 2.2) * 0.22


func _make() -> void:
	_bumps.seed = config.noise_seed
	_bumps.frequency = 0.09
	_measure()
	_build_rock()
	_free_squares()
	_open_way_out()
	_furnish()


## x: metres inside the rock face, y: height of the roof there.
func _shape(spot: Vector2) -> Vector2:
	var rough := _bumps.get_noise_2dv(spot * 1.6) * ROUGH
	var deep := -INF
	var roof := 0.0
	for room in config.rooms:
		var inside := room.z - spot.distance_to(Vector2(room.x, room.y)) + rough
		deep = maxf(deep, inside)
		roof = maxf(roof, room.w * _arch(inside / (room.w * LEAN)))
	for way in _ways:
		var close := Geometry2D.get_closest_point_to_segment(spot, way[0], way[1])
		var inside := config.tunnel_width * 0.5 - spot.distance_to(close) + rough * 0.35
		deep = maxf(deep, inside)
		roof = maxf(roof, config.tunnel_height * _arch(inside / (config.tunnel_height * LEAN)))
	return Vector2(deep, roof)


## 0 at the foot of a wall, steep at first, 1 where the roof is flat.
func _arch(inside: float) -> float:
	var rest := 1.0 - clampf(inside, 0.0, 1.0)
	return sqrt(1.0 - rest * rest)


func _measure() -> void:
	for pair in config.tunnels:
		var a := config.rooms[int(pair.x)]
		var b := config.rooms[int(pair.y)]
		_ways.append(PackedVector2Array([Vector2(a.x, a.y), Vector2(b.x, b.y)]))
	var first := config.rooms[0]
	var out := _exit_way()
	_ways.append(PackedVector2Array([Vector2(first.x, first.y), Vector2(first.x, first.y) + out * (first.z + EXIT_LENGTH)]))
	var bounds := Rect2(_ways.back()[1], Vector2.ZERO)
	for room in config.rooms:
		bounds = bounds.merge(Rect2(room.x - room.z, room.y - room.z, room.z * 2.0, room.z * 2.0))
	bounds = bounds.grow(MARGIN)
	_corner = bounds.position.floor()
	_wide = ceili(bounds.size.x / STEP) + 2
	_long = ceili(bounds.size.y / STEP) + 2
	_depth.resize(_wide * _long)
	_roof.resize(_wide * _long)
	for z in _long:
		for x in _wide:
			var found := _shape(_corner + Vector2(x, z) * STEP)
			_depth[z * _wide + x] = found.x
			_roof[z * _wide + x] = found.y


func _exit_way() -> Vector2:
	return Vector2(0.0, 1.0).rotated(-deg_to_rad(config.exit_turn))


## The two sheets, only where one of a square's corners is inside.
func _build_rock() -> void:
	var ground := SurfaceTool.new()
	var roof := SurfaceTool.new()
	for sheet: SurfaceTool in [ground, roof]:
		sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
		sheet.set_smooth_group(0)
	var numbers := {}
	for z in _long - 1:
		for x in _wide - 1:
			var corners := [z * _wide + x, z * _wide + x + 1, (z + 1) * _wide + x + 1, (z + 1) * _wide + x]
			if not corners.any(func(i: int) -> bool: return _depth[i] > 0.0):
				continue
			for i: int in corners:
				if not numbers.has(i):
					numbers[i] = numbers.size()
					var at := _edge_point(i)
					var low := floor_at(Vector2(at.x, at.z))
					ground.add_vertex(Vector3(at.x, low, at.z))
					roof.add_vertex(Vector3(at.x, low + at.y, at.z))
			var a: int = numbers[corners[0]]
			var b: int = numbers[corners[1]]
			var c: int = numbers[corners[2]]
			var d: int = numbers[corners[3]]
			for i: int in [a, b, c, a, c, d]:
				ground.add_index(i)
			for i: int in [a, c, b, a, d, c]:
				roof.add_index(i)
	var body := StaticBody3D.new()
	add_child(body)
	for pair: Array in [[ground, config.floor_look], [roof, config.wall]]:
		var sheet: SurfaceTool = pair[0]
		sheet.generate_normals()
		var mesh := sheet.commit()
		var look := MeshInstance3D.new()
		look.mesh = mesh
		look.material_override = pair[1]
		add_child(look)
		var solid := ConcavePolygonShape3D.new()
		solid.set_faces(mesh.get_faces())
		solid.backface_collision = true
		var shape := CollisionShape3D.new()
		shape.shape = solid
		body.add_child(shape)


## A point of the grid. Those behind the rock face are pulled onto it.
## y: height of the roof over the floor.
func _edge_point(i: int) -> Vector3:
	@warning_ignore("integer_division")
	var cell := Vector2i(i % _wide, i / _wide)
	var spot := _corner + Vector2(cell) * STEP
	var deep := _depth[i]
	if deep > 0.0:
		return Vector3(spot.x, _roof[i] * (1.0 + _bumps.get_noise_2dv(spot * 3.1) * 0.35), spot.y)
	spot += _inward(cell) * minf(-deep, STEP)
	return Vector3(spot.x, 0.0, spot.y)


## The way from the rock face into the cave.
func _inward(cell: Vector2i) -> Vector2:
	var left := _depth[cell.y * _wide + maxi(cell.x - 1, 0)]
	var right := _depth[cell.y * _wide + mini(cell.x + 1, _wide - 1)]
	var back := _depth[maxi(cell.y - 1, 0) * _wide + cell.x]
	var front := _depth[mini(cell.y + 1, _long - 1) * _wide + cell.x]
	return Vector2(right - left, front - back).normalized()


func _free_squares() -> void:
	var from := Vector2i(_corner)
	_open.region = Rect2i(from, Vector2i(ceili(_wide * STEP), ceili(_long * STEP)))
	_open.update()
	for x in range(_open.region.position.x, _open.region.end.x):
		for y in range(_open.region.position.y, _open.region.end.y):
			if _shape(Vector2(x + 0.5, y + 0.5)).x < WALK_ROOM:
				_open.set_point_solid(Vector2i(x, y))


func _open_way_out() -> void:
	var first := config.rooms[0]
	var middle := Vector2(first.x, first.y)
	var out := _exit_way()
	var spot := middle + out * (first.z + 1.5)
	start = Transform3D(Basis(Vector3.UP, atan2(out.x, out.y)), Vector3(spot.x, floor_at(spot) + 0.1, spot.y))
	_add_way_out(middle + out * (first.z + EXIT_LENGTH - 1.6), "Go back outside")
	var glow: Node3D = preload("res://scenes/dens/daylight.tscn").instantiate()
	var end := middle + out * (first.z + EXIT_LENGTH - 0.3)
	glow.position = Vector3(end.x, floor_at(end), end.y)
	glow.rotation.y = atan2(-out.x, -out.y)
	add_child(glow)
	_taken.append(Vector3(spot.x, spot.y, 2.5))


func _guard_spots() -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for number in config.guard_rooms:
		var room := config.rooms[number]
		var spot := Vector2(room.x, room.y)
		for i in TRIES:
			var tried := spot + Vector2.from_angle(_luck.randf() * TAU) * room.z * 0.7 * sqrt(_luck.randf())
			if _is_free(Vector2i(tried.floor())) and spots.all(func(other: Vector2) -> bool: return other.distance_to(tried) > 1.6):
				spot = tried
				break
		spots.append(spot)
	return spots


func _furnish() -> void:
	for i in config.chest_rooms.size():
		var found := _by_wall(config.chest_rooms[i], 0.95, 0.9)
		_add_chest(i, found[0], found[1])
	if config.prize != null:
		var room := config.rooms[config.prize_room]
		var stand: PrizeStand = config.prize_scene.instantiate()
		stand.setup(keeper, self, config.prize)
		var spot := Vector2(room.x, room.y)
		stand.position = Vector3(spot.x, floor_at(spot), spot.y)
		add_child(stand)
		_block(spot, 0.7, 1.0)
		_taken.append(Vector3(spot.x, spot.y, 1.8))
	for i in config.gem_rooms.size():
		var found := _by_wall(config.gem_rooms[i], 0.75, 0.9)
		_add_gems(i, found[0], found[1])
	if config.page >= 0:
		var found := _by_wall(config.page_room, 1.3, 0.6)
		var spot: Vector2 = found[0]
		_add_page(config.page, Vector3(spot.x, floor_at(spot), spot.y))
	for prop in config.props:
		if prop.place == DenProp.Place.TUNNEL:
			_line_tunnels(prop)
			continue
		for number in config.rooms.size():
			if (number in prop.rooms) if not prop.rooms.is_empty() else (number > 0 or prop.height > 0.0):
				for i in _luck.randi_range(prop.count.x, prop.count.y):
					_place(prop, number)


func _place(prop: DenProp, number: int) -> void:
	var room := config.rooms[number]
	if prop.place == DenProp.Place.WALL:
		var found := _by_wall(number, prop.gap, maxf(prop.solid, 0.5), prop.height)
		if found[2]:
			_put(prop, found[0], found[1], floor_at(found[0]) + prop.height)
		return
	for i in TRIES:
		var spot := Vector2(room.x, room.y) + Vector2.from_angle(_luck.randf() * TAU) * room.z * 0.75 * sqrt(_luck.randf())
		if not _has_room(spot, maxf(prop.solid, 0.4)) or (prop.solid > 0.0 and _is_on_way(spot)):
			continue
		_taken.append(Vector3(spot.x, spot.y, maxf(prop.solid, 0.4)))
		var out := Vector2.from_angle(_luck.randf() * TAU)
		if prop.place == DenProp.Place.ROOF:
			var thing := _put(prop, spot, out, floor_at(spot) + _shape(spot).y * 0.97)
			thing.basis = thing.basis * Basis(Vector3.RIGHT, PI)
		else:
			_put(prop, spot, out, floor_at(spot) + prop.height)
		return


func _line_tunnels(prop: DenProp) -> void:
	for way in _ways:
		var along := way[1] - way[0]
		var steps := floori(along.length() / prop.count.x)
		for i in range(1, steps):
			var spot := way[0] + along * i / steps
			# Only where it is as narrow as a tunnel.
			if Array(config.rooms).all(func(room: Vector4) -> bool: return spot.distance_to(Vector2(room.x, room.y)) > room.z - 0.3):
				_put(prop, spot, along.normalized(), floor_at(spot))


## A free place beside a wall of this room, the way into the room from there,
## and whether there was one. height: it hangs that high on the wall.
func _by_wall(number: int, gap: float, room_needed: float, height := 0.0) -> Array:
	var room := config.rooms[number]
	var middle := Vector2(room.x, room.y)
	for i in TRIES:
		var way := Vector2.from_angle(_luck.randf() * TAU)
		if _is_on_way(middle + way * room.z):
			continue
		var out := room.z + 2.0
		while out > 1.0:
			var found := _shape(middle + way * out)
			if found.x >= gap and (height <= 0.0 or found.y > height + 0.35):
				break
			out -= 0.1
		var spot := middle + way * out
		if out > 1.0 and _has_room(spot, room_needed, true):
			_taken.append(Vector3(spot.x, spot.y, room_needed))
			return [spot, -way, true]
	return [middle + Vector2.from_angle(_luck.randf() * TAU) * room.z * 0.5, Vector2.RIGHT, false]


func _has_room(spot: Vector2, radius: float, by_wall := false) -> bool:
	if not by_wall and _shape(spot).x < radius + 0.3:
		return false
	return _taken.all(func(other: Vector3) -> bool: return Vector2(other.x, other.y).distance_to(spot) > other.z + radius)


## In front of a tunnel, where nothing may block the way.
func _is_on_way(spot: Vector2) -> bool:
	return _ways.any(func(way: PackedVector2Array) -> bool:
		return Geometry2D.get_closest_point_to_segment(spot, way[0], way[1]).distance_to(spot) < config.tunnel_width * 0.5 + 0.6)
