class_name BranchSnow
extends SnowSpray
## Snow that slides off branches: clumps that drop and powder that trails
## after them.


## Snow from among the branches of a tree. bits: puffs and clumps.
func drop(plant: Plant, bits: Vector2i) -> void:
	# It comes off in a few places, not evenly.
	var from: Array[Vector3] = [plant.crown_point(), plant.crown_point(), plant.crown_point()]
	for i in bits.x:
		_emit(_puffs, from[i % 3] + _ring() * randf_range(0.0, 0.5) * plant.size, _ring() * 0.25 + Vector3.DOWN * randf_range(0.2, 1.4))
	for i in bits.y:
		_emit(_clumps, from[i % 3] + _ring() * randf_range(0.0, 0.4) * plant.size, _ring() * 0.4 + Vector3.DOWN * randf_range(0.0, 1.0))
