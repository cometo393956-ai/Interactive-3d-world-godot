class_name Villa
extends Node3D
## The haunted villa's grounds: its edges, and places to walk inside them.

const TRIES := 30
const EDGE := 2.5

@export var ground: TestGround
@export var clock: GameClock
## Inside the walls, as local x and z. Beyond this is "outside the gate".
@export var grounds := Rect2(-22, -22, 44, 44)
## The building itself, where nobody can stand.
@export var building := Rect2(-16, -22, 32, 16)


func _ready() -> void:
	global_position.y = ground.height_at(global_position.x, global_position.z)
	$Gate.clock = clock


func contains(point: Vector3) -> bool:
	var local := to_local(point)
	return grounds.has_point(Vector2(local.x, local.z))


## A free place in the yard, at least this far from a point if there is one.
func random_spot(away_from := Vector3.INF, distance := 0.0) -> Vector3:
	var map := get_world_3d().navigation_map
	var yard := grounds.grow(-EDGE)
	var found := to_global(Vector3(0.0, 0.0, 6.0))
	for i in TRIES:
		var x := randf_range(yard.position.x, yard.end.x)
		var z := randf_range(yard.position.y, yard.end.y)
		if building.has_point(Vector2(x, z)):
			continue
		var wanted := to_global(Vector3(x, 0.0, z))
		var spot := NavigationServer3D.map_get_closest_point(map, wanted)
		if spot.distance_to(wanted) > 1.0:
			continue
		found = spot
		if away_from == Vector3.INF or spot.distance_to(away_from) >= distance:
			break
	return found
