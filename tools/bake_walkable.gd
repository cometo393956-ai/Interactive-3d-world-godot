extends SceneTree
## Works out where monsters can walk and saves it. Run it after the land, the
## plants, the house or the villa's place have changed:
## godot --headless --script res://tools/bake_walkable.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var start := Time.get_ticks_msec()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(NavGround.SAVED))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var nav: NavGround = main.get_node("NavGround")
	print("made after %d ms" % (Time.get_ticks_msec() - start))
	root.add_child(main)
	print("built after %d ms" % (Time.get_ticks_msec() - start))
	await nav.walkable
	var map := nav.map
	var corners := 0
	var pieces := 0
	for mesh in map.meshes:
		corners += mesh.get_vertices().size()
		pieces += mesh.get_polygon_count()
	print("%d squares, %d corners, %d pieces after %d ms" % [map.meshes.size(), corners, pieces, Time.get_ticks_msec() - start])
	print("saved: ", error_string(ResourceSaver.save(map, NavGround.SAVED, ResourceSaver.FLAG_COMPRESS)))
	quit()
