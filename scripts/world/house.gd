class_name House
extends Node3D
## What monsters need to know about the house: who is safe inside, and where
## to stand to beat on its walls and door. House health comes in Milestone 5.

signal struck(damage: float, at: Vector3)

## Boxes in which Alex counts as inside: the rooms and the balcony.
@export var shelter: Array[AABB] = []

# Attack spot -> the monster using it.
var _claims := {}

@onready var _spots: Array[Node] = $AttackSpots.get_children()


func shelters(point: Vector3) -> bool:
	var local := to_local(point)
	return shelter.any(func(box: AABB) -> bool: return box.has_point(local))


## The closest free place to attack from. Shared once all are taken.
func claim_spot(monster: Node3D) -> Marker3D:
	release_spot(monster)
	var best: Marker3D = null
	var best_distance := INF
	for spot: Marker3D in _spots:
		var distance := spot.global_position.distance_to(monster.global_position)
		if _claims.has(spot):
			distance += 1000.0
		if distance < best_distance:
			best = spot
			best_distance = distance
	_claims[best] = monster
	return best


func release_spot(monster: Node3D) -> void:
	for spot: Marker3D in _claims.keys():
		if _claims[spot] == monster:
			_claims.erase(spot)


func strike(damage: float, at: Vector3) -> void:
	struck.emit(damage, at)
