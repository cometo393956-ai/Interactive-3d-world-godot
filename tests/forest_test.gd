extends SceneTree
## Headless check of Milestone 6B, plants: groups and open trails, the view
## to the villa, wind, shaking shrubs and trees, falling snow, and monsters
## that find their way through the woods.
## Run: godot --headless --fixed-fps 60 --script res://tests/forest_test.gd

const ROUNDS := 5

var _main: Node
var _player: Player
var _input: PlayerInput
var _rig: CameraRig
var _forest: Forest
var _ground: TestGround
var _pack: VillaMonsters
var _clock: GameClock
var _snow: BranchSnow
# These tests are about ghouls.
var _nights: VillaConfig = preload("res://tests/ghoul_nights.gd").use()
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(4)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_player = _main.get_node("Player")
	_input = PlayerInput.new()
	_player.add_child(_input)
	_player.input = _input
	_player.bag.crystals = 100000
	_rig = _player.get_node("CameraRig")
	_forest = _main.get_node("Forest")
	_ground = _main.get_node("TestGround")
	_pack = _main.get_node("VillaMonsters")
	_clock = _main.get_node("Clock")
	_snow = _forest.get_node("BranchSnow")
	_test_groups()
	_test_view()
	while not _pack.is_ready:
		await physics_frame
	await _test_wind()
	await _test_shrubs()
	await _test_shot_tree()
	await _test_falling_snow()
	await _test_ways_through()
	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _test_groups() -> void:
	var counts := {}
	for tree in _forest.trees:
		counts[tree.sort] = counts.get(tree.sort, 0) + 1
	print("      %d trees, %d shrubs" % [_forest.trees.size(), _forest.bushes.size()])
	_check("more trees and shrubs than before", _forest.trees.size() > 800 and _forest.bushes.size() > 1300)
	_check("a few glowing trees (%d)" % counts[_forest.glow_trees], counts[_forest.glow_trees] in range(3, 12))
	_check("twisted trees by the villa (%d)" % _forest.twisted.size(), _forest.twisted.size() >= 8 and _forest.twisted.all(
			func(tree: Plant) -> bool: return _flat(tree.position).distance_to(_ground.config.villa_position) < 42.0))
	# Squares of 12 m: evenly spread trees would leave hardly any empty.
	var squares := {}
	for tree in _forest.trees:
		var square := Vector2i((_flat(tree.position) / 12.0).floor())
		if not Rect2i(-10, -10, 20, 20).has_point(square):
			continue # Only the woods round the house are looked at.
		squares[square] = squares.get(square, 0) + 1
	var full := squares.values().filter(func(n: int) -> bool: return n >= 5).size()
	_check("they stand in groups: %d of 400 squares empty, %d crowded" % [400 - squares.size(), full], 400 - squares.size() > 130 and full > 60)
	var closest := INF
	for tree in _forest.trees:
		if tree.sort != _forest.twisted_trees and tree.sort != _forest.glow_trees:
			closest = minf(closest, _forest.trail_gap(_flat(tree.position)))
	_check("the trails are open (%.1f m)" % closest, closest >= _forest.config.trail_width * 0.5)


func _test_view() -> void:
	var villa: Villa = _main.get_node("Villa")
	var eye := Vector3(0, 4.85, 6.6)
	var blocked := 0
	for x in range(-20, 21, 4):
		for y: float in [3.0, 8.0, 14.0]:
			var there := villa.to_global(Vector3(x, y, 20.0))
			if _forest.trees.any(func(tree: Plant) -> bool: return tree.crossing(eye, there) >= 0.0):
				blocked += 1
	_check("nothing between the balcony and the villa (%d of 33 blocked)" % blocked, blocked == 0)


func _test_wind() -> void:
	var wind: Wind = _main.get_node("Wind")
	_clock.advance(fposmod(12.0 - _clock.hour, 24.0))
	await _wait(30)
	var noon := wind.power
	_check("plants glow only at night", wind.glow < 0.01)
	_clock.advance(fposmod(23.0 - _clock.hour, 24.0))
	await _wait(30)
	_check("more wind in heavy snow (%.2f, %.2f)" % [noon, wind.power], wind.power > noon * 2.0)
	_check("and they glow then", wind.glow > 0.99)
	_clock.advance(fposmod(12.0 - _clock.hour, 24.0))


func _test_shrubs() -> void:
	var bush: Plant = _forest.bushes.filter(func(b: Plant) -> bool: return b.position.length() < 60.0 and b.size > 0.8)[0]
	var before := _snow.total
	await _put(bush.position + Vector3(0, 0.1, 0.1))
	await _wait(60)
	_check("a shrub is still while Alex stands in it", bush.shaken_at == -INF)
	await _put(bush.position + Vector3(0, 0.3, 2.0))
	_rig.yaw = 0.0
	_input.move = Vector2(0, 1)
	await _wait(60)
	_input.move = Vector2.ZERO
	_check("it shakes when he pushes through", bush.shaken_at > 0.0 and _snow.total > before)
	bush.shaken_at = -INF
	await _put(Vector3(3, 0.1, 14))
	var ghoul: Monster = _pack.living()[0]
	ghoul.global_position = bush.position + Vector3.UP * 0.2
	ghoul.velocity = Vector3(2, 0, 0)
	_forest._brush(ghoul, ghoul.velocity)
	_check("and when a monster does", bush.shaken_at > 0.0)
	ghoul.global_position = _main.get_node("Villa").random_spot()


func _test_shot_tree() -> void:
	var tree: Plant = _forest.trees.filter(func(t: Plant) -> bool: return t.sort == _forest.firs and t.size > 1.0)[3]
	var side := Vector3(0, 0, 6)
	await _put(Vector3(tree.position.x, _ground.height_at(tree.position.x, tree.position.z + 6.0) + 0.1, tree.position.z) + side)
	_input.aim = true
	await _wait(40)
	_look_at(tree.position + Vector3.UP * 2.5)
	await _wait(3)
	var before := _snow.total
	_input.fire = true
	await _wait(3)
	_input.fire = false
	await _wait(5)
	_input.aim = false
	_check("shooting a tree shakes snow loose (%d bits)" % (_snow.total - before), _snow.total - before >= _forest.config.shot_bits.x)
	_check("and shakes the tree", tree.shaken_at > 0.0 or _forest.trees.any(func(t: Plant) -> bool: return _forest.now - t.shaken_at < 0.5))


func _test_falling_snow() -> void:
	await _put(Vector3(50, _ground.height_at(50, 44) + 0.2, 44))
	var before := _snow.total
	await _wait(roundi(_forest.config.snow_pause.y * 60.0) + 60)
	_check("now and then snow falls by itself", _snow.total > before)


## Monsters walk from all over the land to the house, through the woods.
func _test_ways_through() -> void:
	await _put(Vector3(-2, 3.5, 1)) # Upstairs: nobody sees him.
	_clock.advance(fposmod(21.0 - _clock.hour, 24.0))
	var house: House = _main.get_node("House")
	house.health.setup(1000000.0)
	house.door.setup(1000000.0)
	var walkers := _pack.living()
	var map: RID = _forest.get_world_3d().navigation_map
	var chance := RandomNumberGenerator.new()
	chance.seed = 9
	var arrived := func() -> int: return walkers.filter(func(m: Monster) -> bool: return m.is_attacking_house()).size()
	for round_ in ROUNDS:
		var starts: Array[Vector3] = []
		for walker in walkers:
			walker.marches = true
			var spot := Vector3.ZERO
			while _forest.density_at(_flat(spot)) < 0.12 or spot.length() < 45.0 or not _forest._is_outside_villa(_flat(spot), 2.0):
				var x := chance.randf_range(-105, 105)
				var z := chance.randf_range(-105, 105)
				spot = NavigationServer3D.map_get_closest_point(map, Vector3(x, _ground.height_at(x, z), z))
			starts.append(spot)
			walker.rush_from(spot)
		for i in 90:
			await _wait(60)
			if arrived.call() == walkers.size():
				break
		for i in walkers.size():
			if not walkers[i].is_attacking_house():
				print("      stuck: from %s at %s, %s" % [starts[i], walkers[i].global_position, walkers[i].state])
		_check("%d of %d monsters came through the woods to the house" % [arrived.call(), walkers.size()], arrived.call() == walkers.size())
		_clock.advance(fposmod(21.0 - _clock.hour, 24.0) if _clock.hour < 21.0 else 0.0)


func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


func _look_at(point: Vector3) -> void:
	var gap := (point - _player.eye_position()).normalized()
	_rig.pitch = asin(gap.y)
	_rig.yaw = atan2(-gap.x, -gap.z)


func _put(at: Vector3) -> void:
	_player.position = at
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await _wait(5)


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
