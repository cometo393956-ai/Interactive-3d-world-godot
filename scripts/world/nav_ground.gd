class_name NavGround
extends Node3D
## Where monsters can walk between the villa and the house, in squares that
## join at their edges. It is worked out beforehand and only loaded here. When
## the land has changed since, it is worked out again, which takes a while.

signal walkable

const SAVED := "res://data/world/walkable.res"
const SQUARE := 60.0
# Cells beyond a square's edge that are looked at as well, so that two
# squares fit together.
const BORDER := 1.5

## The settings: how big a monster is and what it can climb.
@export var settings: NavigationMesh
## The part of the land that is walkable (x, z, width, depth).
@export var area := Rect2(-300, -120, 420, 480)
@export var ground: TestGround
@export var forest: Forest
@export var flytraps: Flytraps
@export var villa: Villa

var is_walkable := false
var map: WalkableMap


func _ready() -> void:
	# The ground and house build themselves in _ready, so wait for them.
	await get_tree().physics_frame
	if ResourceLoader.exists(SAVED):
		map = load(SAVED)
	if map == null or map.key != key():
		print("The land has changed: working out where monsters can walk. Run tools/bake_walkable.gd.")
		map = await bake()
	for mesh in map.meshes:
		var region := NavigationRegion3D.new()
		region.navigation_mesh = mesh
		add_child(region)
	# The navigation map takes the new meshes in a few ticks later.
	var at_door := Vector3(0.0, 0.0, 12.0)
	var ways := get_world_3d().navigation_map
	while NavigationServer3D.map_get_iteration_id(ways) == 0 or NavigationServer3D.map_get_closest_point(ways, at_door).distance_to(at_door) > 2.0:
		await get_tree().physics_frame
	is_walkable = true
	walkable.emit()


## Stands for everything solid that decides where monsters can walk.
func key() -> String:
	var words := str(villa.transform, area, SQUARE)
	for config: Resource in [ground.config, forest.config, flytraps.config, forest.firs, forest.frost_trees, forest.giants, forest.twisted_trees]:
		for property in config.get_property_list():
			if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.type != TYPE_OBJECT and not "wind" in property.name:
				words += str(property.name, config.get(property.name))
	return words.md5_text()


func bake() -> WalkableMap:
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(settings, source, get_tree().root)
	var made := WalkableMap.new()
	made.key = key()
	var waiting := [0]
	for x in ceili(area.size.x / SQUARE):
		for z in ceili(area.size.y / SQUARE):
			var mesh: NavigationMesh = settings.duplicate()
			var corner := area.position + Vector2(x, z) * SQUARE
			mesh.border_size = BORDER
			mesh.filter_baking_aabb = AABB(Vector3(corner.x - BORDER, -60, corner.y - BORDER), Vector3(SQUARE + BORDER * 2.0, 120, SQUARE + BORDER * 2.0))
			made.meshes.append(mesh)
			waiting[0] += 1
			NavigationServer3D.bake_from_source_geometry_data_async(mesh, source, func() -> void: waiting[0] -= 1)
	while waiting[0] > 0:
		await get_tree().process_frame
	return made
