extends SceneTree
## Headless test of the long way from the villa to the house: everybody who
## marches gets there, from wherever around the villa they start. Run:
## godot --headless --fixed-fps 60 --script res://tests/march_test.gd

const LONGEST := 280.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.use_folder("user://test_march/")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	var pack: VillaMonsters = main.get_node("VillaMonsters")
	var ground: TestGround = main.get_node("TestGround")
	var villa: Villa = main.get_node("Villa")
	while not pack.is_ready:
		await physics_frame
	(main.get_node("Player") as Player).global_position = Vector3(-2, 3.5, 1) # Upstairs: nobody sees him.
	var clock: GameClock = main.get_node("Clock")
	clock.day = 5
	clock.advance(fposmod(20.0 - clock.hour, 24.0))
	var house: House = main.get_node("House")
	house.health.setup(1000000.0)
	house.door.setup(1000000.0)
	var map := ground.get_world_3d().navigation_map
	var walkers := pack.living().filter(func(monster: Monster) -> bool: return not monster is Bat)
	for monster: Monster in walkers:
		monster.health.setup(100000.0)
		monster.marches = true
		var out := Vector2.from_angle(randf() * TAU) * randf_range(35.0, 60.0)
		var spot := villa.global_position + Vector3(out.x, 0, out.y)
		spot.y = ground.height_at(spot.x, spot.z)
		monster.rush_from(NavigationServer3D.map_get_closest_point(map, spot))
	var away := walkers
	var ticks := 0
	while not away.is_empty() and ticks < LONGEST * 60.0:
		away = away.filter(func(monster: Monster) -> bool: return monster.global_position.length() > 16.0)
		await physics_frame
		ticks += 1
	for monster: Monster in away:
		print("      missing: %s at %s" % [monster.config.display_name, monster.global_position.round()])
	var passed := away.is_empty() and walkers.size() >= 10
	print("%s  all %d walk the 300 m to the house, the last in %d s" % ["PASS" if passed else "FAIL", walkers.size(), ticks / 60])
	Game.forget_folder()
	print("RESULT: %s" % ("ALL PASSED" if passed else "1 FAILED"))
	quit(0 if passed else 1)
