class_name Plant
extends RefCounted
## One tree or shrub. It is drawn together with its neighbours of the same
## shape, so it only knows its place in their lists.

var sort: PlantConfig
var position := Vector3.ZERO
var size := 1.0
## Drawn in these, at this place.
var drawn: Array[MultiMesh] = []
var index := 0
## When it was last shaken, by the forest's clock.
var shaken_at := -INF


## Bends it that way and lets it swing back. The shaders do the rest.
func shake(way: Vector2, strength: float, now: float) -> void:
	shaken_at = now
	for group in drawn:
		group.set_instance_custom_data(index, Color(way.x, way.y, strength, now))


## A random point among its branches.
func crown_point() -> Vector3:
	var out := Vector2.from_angle(randf() * TAU) * sort.crown_radius * sqrt(randf_range(0.05, 0.8))
	var height := lerpf(sort.crown_from, sort.crown_to, randf_range(0.15, 0.75))
	return position + Vector3(out.x, height, out.y) * size


## Where a line runs through its trunk or branches: 0 at from, 1 at to.
## Negative if it misses.
func crossing(from: Vector3, to: Vector3) -> float:
	var way := Vector2(to.x - from.x, to.z - from.z)
	var gap := Vector2(position.x - from.x, position.z - from.z)
	var along := clampf(gap.dot(way) / maxf(way.length_squared(), 0.001), 0.0, 1.0)
	var height := (lerpf(from.y, to.y, along) - position.y) / size
	var reach := (sort.crown_radius if height > sort.crown_from else sort.trunk_radius + 0.2) * size
	if gap.distance_squared_to(way * along) > reach * reach:
		return -1.0
	return along if height > 0.0 and height < sort.crown_to else -1.0
