class_name VillaGate
extends Node3D
## Iron gate. By day it is shut and opens only for Alex, or for monsters on
## their way home. All night it stands open.

const OPEN_ANGLE := deg_to_rad(100.0)
const OPEN_TIME := 0.9
const BARS := 8
# A monster this far inside is through, and needs the gate no more.
const PASSED := 1.5

@export var width := 5.0
@export var height := 3.8
@export var iron: Material

## Set by the Villa.
var clock: GameClock
## 0 shut, 1 open.
var openness := 0.0

@onready var _left: Node3D = $Left
@onready var _right: Node3D = $Right
@onready var _area: Area3D = $Area
@onready var _shape: CollisionShape3D = $Solid/Shape


func _ready() -> void:
	_build_leaf(_left, 1.0)
	_build_leaf(_right, -1.0)


func _physics_process(delta: float) -> void:
	var target := 1.0 if clock.is_night() or _is_wanted_open() else 0.0
	openness = move_toward(openness, target, delta / OPEN_TIME)
	var angle := smoothstep(0.0, 1.0, openness) * OPEN_ANGLE
	_left.rotation.y = angle
	_right.rotation.y = -angle
	_shape.disabled = openness > 0.4


func _is_wanted_open() -> bool:
	return _area.get_overlapping_bodies().any(func(body: Node3D) -> bool:
		return body is Player or (body is Monster and body.is_going_home() \
				and to_local(body.global_position).z > -PASSED))


## side: which way the leaf reaches from its hinge, along local x.
func _build_leaf(hinge: Node3D, side: float) -> void:
	var length := width * 0.5
	for level: float in [0.25, height * 0.55, height - 0.3]:
		_add_bar(hinge, Vector3(side * length * 0.5, level, 0.0), Vector3(length, 0.1, 0.08))
	for i in BARS:
		var x := side * length * (i + 0.5) / BARS
		_add_bar(hinge, Vector3(x, height * 0.5, 0.0), Vector3(0.06, height, 0.06))


func _add_bar(hinge: Node3D, center: Vector3, size: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = iron
	var bar := MeshInstance3D.new()
	bar.mesh = mesh
	bar.position = center
	hinge.add_child(bar)
