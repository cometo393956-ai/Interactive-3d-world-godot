class_name TrapLayer
extends Node3D
## Lets Alex put traps on the snow around the house, and remembers them.
## The key shows where the trap would go, the trigger puts it there.

signal placed(config: TrapConfig)
signal went_off(victims: int)
signal said(text: String)

@export var rules: TrapRules
@export var player: Player
@export var house: House
@export var ground: TestGround
@export var good_look: Material
@export var bad_look: Material

## The kind he is about to place. Null when he is not placing any.
var choice: TrapConfig

var _ghost: Node3D


func _ready() -> void:
	add_to_group(Progress.SAVED)


func _physics_process(_delta: float) -> void:
	if player.input.take_trap():
		_next_choice()
	if choice == null:
		return
	if player.is_dead() or player.is_perched() or player.input.aim:
		_put_away()
		return
	var spot := _spot()
	var problem := reason_not_to_place(spot)
	_ghost.global_position = spot
	_ghost.basis = _lie_on_snow(spot, player.view_yaw())
	_tint(good_look if problem == "" else bad_look)
	if player.input.take_place():
		if problem == "":
			var kind := choice
			player.bag.take(kind.id)
			place(kind, spot, player.view_yaw())
			placed.emit(kind)
			if player.bag.count(kind.id) == 0:
				_put_away()
		else:
			said.emit(problem)


func traps() -> Array[Trap]:
	var all: Array[Trap] = []
	for child in get_children():
		if child is Trap and not child.is_queued_for_deletion():
			all.append(child)
	return all


func is_placing() -> bool:
	return choice != null


## Why no trap can stand here. Empty when it can.
func reason_not_to_place(spot: Vector3) -> String:
	if traps().size() >= rules.most:
		return "%d traps are the most" % rules.most
	if house.is_inside(spot) or house.porch.has_point(house.to_local(spot)):
		return "Not in the house"
	if spot.distance_to(house.global_position) > rules.house_range:
		return "Too far from the house"
	if absf(spot.y - player.global_position.y) > 1.2:
		return "Not here"
	for trap in traps():
		if trap.global_position.distance_to(spot) < rules.gap:
			return "Too close to another trap"
	return ""


func place(kind: TrapConfig, spot: Vector3, turn: float, uses := 0) -> Trap:
	var trap: Trap = kind.scene.instantiate()
	trap.config = kind
	trap.uses_left = uses
	trap.turn = turn
	trap.position = spot
	trap.basis = _lie_on_snow(spot, turn)
	add_child(trap)
	trap.went_off.connect(func(victims: int) -> void: went_off.emit(victims))
	trap.pick_up.used.connect(func() -> void:
		player.bag.add(kind.id)
		trap.queue_free())
	return trap


func save_key() -> String:
	return "traps"


func to_save() -> Dictionary:
	return {"all": traps().map(func(trap: Trap) -> Dictionary: return {
			"id": trap.config.id, "x": trap.position.x, "z": trap.position.z, "turn": trap.turn, "uses": trap.uses_left})}


func from_save(data: Dictionary) -> void:
	for trap in traps():
		trap.queue_free()
	for one: Dictionary in data.all:
		for kind in rules.kinds:
			if kind.id == StringName(one.id):
				place(kind, Vector3(one.x, ground.height_at(one.x, one.z), one.z), one.turn, int(one.uses))


## The next kind he carries, then none.
func _next_choice() -> void:
	var kinds := rules.kinds.filter(func(kind: TrapConfig) -> bool: return player.bag.count(kind.id) > 0)
	if kinds.is_empty():
		said.emit("You have no traps. Elira sells them")
		return
	var next := kinds.find(choice) + 1
	_put_away()
	if next < kinds.size():
		choice = kinds[next]
		player.input.places = true
		var model: Trap = choice.scene.instantiate()
		_ghost = model.get_node("Look")
		model.remove_child(_ghost)
		_ghost.owner = null
		model.free()
		add_child(_ghost)
		said.emit("Click to place the %s. X for the next" % choice.title.to_lower())


func _put_away() -> void:
	choice = null
	player.input.places = false
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null


func _spot() -> Vector3:
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, player.view_yaw()) * rules.reach
	var spot := player.global_position + ahead
	spot.y = ground.height_at(spot.x, spot.z)
	return spot


func _lie_on_snow(spot: Vector3, turn: float) -> Basis:
	return Basis(Quaternion(Vector3.UP, ground.slope_at(Vector2(spot.x, spot.z)))) * Basis(Vector3.UP, turn)


func _tint(material: Material) -> void:
	for mesh: MeshInstance3D in _ghost.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = material
