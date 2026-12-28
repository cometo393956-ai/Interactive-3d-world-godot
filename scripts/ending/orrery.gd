extends Node
## Puts Miss Lucy's machine of little worlds on its table and turns it.

const PLACE := Vector3(-2.35, 1.03, -3.35)
const SPEEDS: Array[float] = [0.5, -0.3, 0.17]

var _rings: Array[Node3D] = []


func _ready() -> void:
	var room: Node3D = $"../Room"
	(room.find_child("orrery_stand") as Node3D).position = PLACE
	for i in SPEEDS.size():
		var ring: Node3D = room.find_child("orrery_ring%d" % i)
		ring.position += PLACE
		_rings.append(ring)


func _process(delta: float) -> void:
	for i in _rings.size():
		_rings[i].rotate_object_local(Vector3.UP, SPEEDS[i] * delta)
