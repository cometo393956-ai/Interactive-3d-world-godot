class_name NavGround
extends NavigationRegion3D
## Works out where monsters can walk, in the background, when the world
## loads. It reads every solid under the nodes in the "navigation" group.

signal walkable

var is_walkable := false


func _ready() -> void:
	# The ground and house build themselves in _ready, so wait for them.
	await get_tree().physics_frame
	bake_navigation_mesh(true)
	await bake_finished
	# The navigation map takes the new mesh in a few ticks later.
	var map := get_navigation_map()
	while NavigationServer3D.map_get_closest_point_owner(map, Vector3.ZERO) != get_rid():
		await get_tree().physics_frame
	is_walkable = true
	walkable.emit()
