class_name VillaGate
extends Node3D
## Iron gate. By day it is shut and opens only for Alex, or for monsters on
## their way home. All night it stands open.

const OPEN_ANGLE := deg_to_rad(100.0)
const OPEN_TIME := 0.9
# A monster this far inside is through, and needs the gate no more.
const PASSED := 1.5

@export var width := 5.0
@export var height := 3.8
## The two leaves, each standing on its hinge.
@export var leaves: PackedScene

## Set by the Villa.
var clock: GameClock
## 0 shut, 1 open.
var openness := 0.0

@onready var _left: Node3D = $Left
@onready var _right: Node3D = $Right
@onready var _area: Area3D = $Area
@onready var _shape: CollisionShape3D = $Solid/Shape


func _ready() -> void:
	var model := leaves.instantiate()
	_hang(_left, model.get_node("LeafLeft"))
	_hang(_right, model.get_node("LeafRight"))
	model.free()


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


## Hangs a leaf of the gate model on its hinge.
func _hang(hinge: Node3D, leaf: MeshInstance3D) -> void:
	leaf.owner = null
	leaf.reparent(hinge, false)
	var full := leaf.get_aabb().size
	leaf.scale = Vector3(width * 0.5 / full.x, height / full.y, 1.4)
