class_name FrontDoor
extends StaticBody3D
## The front door. Alex opens and shuts it with E. Shut, it keeps monsters
## out until they break it. It opens by itself for monsters going home.
## Local +z is outside.

signal broken

const OPEN_ANGLE := deg_to_rad(105.0)
const OPEN_TIME := 0.35
const PASSABLE := 0.4
const PLANKS := 5
const PLANK_THICKNESS := 0.07
const SHAKE_TIME := 0.25
const SHAKE_ANGLE := deg_to_rad(4.0)
# Nobody may stand this close to its line when it falls shut.
const DOORWAY := Vector2(0.95, 0.75)
# A monster this far outside is through.
const PASSED := 0.8

@export var width := 1.4
@export var height := 2.3
@export var wood: Material
@export var dust_scene: PackedScene

var is_broken := false
## 0 shut, 1 open.
var openness := 0.0

var _wants_open := false
var _shake := 0.0
var _planks: Array[MeshInstance3D] = []

@onready var health: Health = $Health
@onready var _hinge: Node3D = $Hinge
@onready var _shape: CollisionShape3D = $Shape
@onready var _area: Area3D = $Area
@onready var _handle: Interactable = $Handle
@onready var _wreck: Node3D = $Wreck


func _ready() -> void:
	_build_leaf()
	_handle.used.connect(func() -> void:
		_wants_open = not _wants_open
		Sounds.play_at("world/door_open" if _wants_open else "world/door_close", global_position))
	health.died.connect(func(_hit: Hit) -> void: _break())


func setup(max_health: float) -> void:
	health.setup(max_health)


## Nothing stops a body from walking through.
func is_passable() -> bool:
	return is_broken or openness > PASSABLE


func strike(damage: float) -> void:
	if is_broken:
		return
	_shake = SHAKE_TIME
	health.lose(damage)
	_show_planks()


## As good as new, and shut as soon as the doorway is free.
func mend() -> void:
	is_broken = false
	_wants_open = false
	health.revive()
	_show_planks()


func _physics_process(delta: float) -> void:
	_handle.prompt = "" if is_broken else ("Shut the door" if _wants_open else "Open the door")
	_shape.disabled = is_passable()
	_wreck.visible = is_broken
	if is_broken:
		return
	var target := 1.0 if _wants_open or _lets_monster_out() else 0.0
	if target > openness or not _is_doorway_taken():
		openness = move_toward(openness, target, delta / OPEN_TIME)
	_shake = maxf(_shake - delta, 0.0)
	var shake := sin(_shake * 70.0) * SHAKE_ANGLE * _shake / SHAKE_TIME
	_hinge.rotation.y = smoothstep(0.0, 1.0, openness) * OPEN_ANGLE + shake


func _break() -> void:
	is_broken = true
	openness = 1.0
	var dust: Impact = dust_scene.instantiate()
	owner.add_child(dust)
	dust.burst(global_position + Vector3.UP * height * 0.5, -global_basis.z)
	broken.emit()


func _lets_monster_out() -> bool:
	return _area.get_overlapping_bodies().any(func(body: Node3D) -> bool:
		return body is Monster and body.is_going_home() and to_local(body.global_position).z < PASSED)


func _is_doorway_taken() -> bool:
	return _area.get_overlapping_bodies().any(func(body: Node3D) -> bool:
		var local := to_local(body.global_position)
		return absf(local.x) < DOORWAY.x and absf(local.z) < DOORWAY.y)


func _build_leaf() -> void:
	var plank := width / PLANKS
	for i in PLANKS:
		_planks.append(_add_board(Vector3(plank * (i + 0.5), height * 0.5, 0.0), Vector3(plank - 0.015, height, PLANK_THICKNESS)))
	for level: float in [0.35, height - 0.35]:
		_add_board(Vector3(width * 0.5, level, -0.06), Vector3(width - 0.06, 0.14, 0.05))


func _add_board(center: Vector3, size: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = wood
	var board := MeshInstance3D.new()
	board.mesh = mesh
	board.position = center
	_hinge.add_child(board)
	return board


## Planks come loose one by one as the door weakens. They leave no gap, for
## the door still stops shots.
func _show_planks() -> void:
	_hinge.visible = not is_broken
	var whole := ceili(health.current / health.max_health * PLANKS)
	for i in PLANKS:
		# From the middle outwards.
		var plank := _planks[[2, 3, 1, 4, 0][i]]
		var side := 1.0 if i % 2 == 0 else -1.0
		var is_loose := i < PLANKS - whole
		plank.rotation = Vector3(-0.06, 0.3 * side, 0.05 * side) if is_loose else Vector3.ZERO
		plank.position.z = -0.07 if is_loose else 0.0
