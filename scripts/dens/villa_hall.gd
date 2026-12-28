class_name VillaHall
extends Den
## Rooms in a house, built from a map with one letter for each square metre.

const DOOR_HEIGHT := 2.7
const PANEL_HEIGHT := 1.3
const WALL := "#"
const NOTHING := " "
const DOORWAY := "+"
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
# Letters with a meaning of their own.
const ENTRY := "E"
const CHEST := "C"
const PORTAL := "M"
const PAGES := "PQ"

var portal: MonsterPortal

var _guard_places: Dictionary[int, Vector2] = {}


func _make() -> void:
	_open.region = Rect2i(0, 0, config.plan[0].length(), config.plan.size())
	_open.update()
	_build_walls()
	for z in config.plan.size():
		for x in config.plan[z].length():
			_furnish(Vector2i(x, z), config.plan[z][x])


func _letter(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= config.plan.size() or cell.x < 0 or cell.x >= config.plan[cell.y].length():
		return NOTHING
	return config.plan[cell.y][cell.x]


## 0 in a wall.
func _height(cell: Vector2i) -> float:
	match _letter(cell):
		WALL, NOTHING: return 0.0
		DOORWAY: return DOOR_HEIGHT
	return config.room_height


func _build_walls() -> void:
	var sheets: Dictionary[Material, SurfaceTool] = {}
	for look: Material in [config.wall, config.wainscot, config.floor_look, config.roof_look]:
		if not sheets.has(look):
			sheets[look] = SurfaceTool.new()
			sheets[look].begin(Mesh.PRIMITIVE_TRIANGLES)
	var body := StaticBody3D.new()
	add_child(body)
	for z in config.plan.size():
		for x in config.plan[z].length():
			var cell := Vector2i(x, z)
			var height := _height(cell)
			if height <= 0.0:
				_open.set_point_solid(cell)
				continue
			_quad(sheets[config.floor_look], Vector3(x, 0, z), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3.UP)
			_quad(sheets[config.roof_look], Vector3(x, height, z), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3.DOWN)
			for side in SIDES:
				var other := _height(cell + side)
				if other >= height:
					continue
				var foot := Vector3(x + 0.5 + side.x * 0.5, 0.0, z + 0.5 + side.y * 0.5)
				var along := Vector3(absi(side.y), 0.0, absi(side.x))
				var inward := Vector3(-side.x, 0.0, -side.y)
				foot -= along * 0.5
				if other < PANEL_HEIGHT:
					_quad(sheets[config.wainscot], foot + Vector3.UP * other, along, Vector3.UP * (PANEL_HEIGHT - other), inward)
				var from := maxf(other, PANEL_HEIGHT)
				_quad(sheets[config.wall], foot + Vector3.UP * from, along, Vector3.UP * (height - from), inward)
				if other == 0.0:
					_add_box(body, Vector3(x + side.x + 0.5, height * 0.5, z + side.y + 0.5), Vector3(1, height, 1))
	var size := Vector3(_open.region.size.x, 1.0, _open.region.size.y)
	_add_box(body, Vector3(size.x * 0.5, -0.5, size.z * 0.5), size)
	_add_box(body, Vector3(size.x * 0.5, config.room_height + 0.5, size.z * 0.5), size)
	for look in sheets:
		var shown := MeshInstance3D.new()
		shown.mesh = sheets[look].commit()
		shown.material_override = look
		add_child(shown)


func _quad(sheet: SurfaceTool, corner: Vector3, a: Vector3, b: Vector3, out: Vector3) -> void:
	var order := [corner, corner + a, corner + a + b, corner + b]
	if a.cross(b).dot(out) > 0.0:
		order.reverse()
	for i: int in [0, 1, 2, 0, 2, 3]:
		sheet.set_normal(out)
		sheet.add_vertex(order[i])


func _add_box(body: StaticBody3D, middle: Vector3, size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = middle
	body.add_child(shape)


func _furnish(cell: Vector2i, letter: String) -> void:
	var spot := Vector2(cell) + Vector2(0.5, 0.5)
	var out := _away_from_wall(cell)
	if letter == ENTRY:
		start = Transform3D(Basis(Vector3.UP, atan2(-out.x, -out.y)), Vector3(spot.x, 0.1, spot.y) + Vector3(out.x, 0, out.y) * 1.2)
		_add_way_out(spot, "Go back out to the yard")
	elif letter == CHEST:
		_add_chest(cell.x, spot, out)
	elif letter == PORTAL:
		portal = config.prize_scene.instantiate()
		portal.setup(keeper)
		portal.position = Vector3(spot.x, 0.0, spot.y)
		portal.rotation.y = atan2(out.x, out.y)
		add_child(portal)
		_block(spot, 0.9, 1.0)
	elif letter in PAGES:
		_add_page(config.page + PAGES.find(letter), Vector3(spot.x, 0.0, spot.y))
	elif letter.is_valid_int():
		_guard_places[letter.to_int()] = spot
	if config.legend.has(letter):
		var prop := config.legend[letter]
		if prop.place == DenProp.Place.WALL:
			spot -= out * (0.5 - prop.gap)
		_put(prop, spot, out, prop.height)


## Things look away from the wall beside them.
func _away_from_wall(cell: Vector2i) -> Vector2:
	for side in SIDES:
		if _height(cell + side) == 0.0 and _height(cell - side) > 0.0:
			return Vector2(-side)
	return Vector2(0, 1)


func _guard_spots() -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for i in config.guards.size():
		spots.append(_guard_places[i])
	return spots
