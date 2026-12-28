extends SceneTree
## Headless check of Milestone 6B, climbable trees: up, aim, shoot, down,
## and monsters that shake Alex out of the tree.
## Run: godot --headless --fixed-fps 60 --script res://tests/climb_test.gd

var _main: Node
var _player: Player
var _input: PlayerInput
var _rig: CameraRig
var _forest: Forest
var _pack: VillaMonsters
var _clock: GameClock
# These tests are about ghouls.
var _nights: VillaConfig = preload("res://tests/ghoul_nights.gd").use()
var _failures := 0
var _blows := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(6)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_player = _main.get_node("Player")
	_input = PlayerInput.new()
	_player.add_child(_input)
	_player.input = _input
	_player.bag.crystals = 100000
	_rig = _player.get_node("CameraRig")
	_forest = _main.get_node("Forest")
	_pack = _main.get_node("VillaMonsters")
	_clock = _main.get_node("Clock")
	_player.was_hit.connect(func(_hit: Hit) -> void: _blows += 1)
	while not _pack.is_ready:
		await physics_frame
	_test_places()
	for tree in _forest.climb_trees:
		await _test_climb(tree)
	await _test_aim(_forest.climb_trees[0])
	await _test_siege(_forest.climb_trees[1])
	await _test_dawn(_forest.climb_trees[3])
	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _test_places() -> void:
	var trees := _forest.climb_trees
	_check("a few giant trees (%d)" % trees.size(), trees.size() in range(3, 7))
	_check("away from the house and out of the view", trees.all(func(tree: ClimbTree) -> bool:
		return tree.position.length() > 50.0 and not _forest.is_in_view(Vector2(tree.position.x, tree.position.z))))
	var map: RID = _forest.get_world_3d().navigation_map
	var bad := 0
	for tree in trees:
		for i in ClimbTree.FIRST_RING + ClimbTree.SECOND_RING:
			var spot := tree.spot_position(i)
			if NavigationServer3D.map_get_closest_point(map, spot).distance_to(spot) > 0.5:
				bad += 1
	_check("monsters can stand all round them (%d places blocked)" % bad, bad == 0)


func _test_climb(tree: ClimbTree) -> void:
	await _walk_up(tree)
	var prompt := _player.interactor.target
	_check("close to a tree it says Climb", prompt != null and prompt.prompt == "Climb")
	var start := _player.global_position
	_input.queue_interact()
	var smooth := true
	var last := start
	for i in 60 * 5:
		await physics_frame
		smooth = smooth and last.distance_to(_player.global_position) < 0.25
		last = _player.global_position
		if _player.is_perched():
			break
	_check("he climbs %.1f m without a jump" % (last.y - start.y), _player.is_perched() and smooth and last.y - start.y > 4.5)
	_input.move = Vector2(0, 1)
	_input.queue_jump()
	await _wait(40)
	_input.move = Vector2.ZERO
	_check("he stays on his branch", _player.global_position.distance_to(last) < 0.01)
	prompt = _player.interactor.target
	_check("it says Climb down", prompt != null and prompt.prompt == "Climb down")
	_input.queue_interact()
	await _until(func() -> bool: return _player.climber.tree == null, 5.0)
	await _wait(30)
	var gap := Vector2(_player.position.x - tree.position.x, _player.position.z - tree.position.z).length()
	_check("he stands beside the trunk again (%.1f m)" % gap, _player.is_on_floor() and gap > 1.4 and gap < 2.5 and _blows == 0)
	_input.move = Vector2(0, 1)
	_rig.yaw = tree.branch_yaw() - Climber.CLIMB_SIDE
	last = _player.position
	await _wait(60)
	_input.move = Vector2.ZERO
	_check("and can walk away", _player.position.distance_to(last) > 2.5)


func _test_aim(tree: ClimbTree) -> void:
	await _climb(tree)
	_input.aim = true
	await _wait(60)
	var camera := _rig.camera
	_check("he aims with more zoom (%.0f degrees)" % camera.fov, camera.fov < _player.gun.config.aim_field_of_view - 8.0 and _rig.aim_blend == 1.0)
	_check("no text in the way", _player.interactor.target == null)
	var eye := camera.global_position
	var moved := 0.0
	for i in 120:
		await process_frame
		moved = maxf(moved, camera.global_position.distance_to(eye))
	_check("the branch keeps his aim still (%.4f m)" % moved, moved < 0.001)
	# A ghoul far below in the open.
	var ghoul := _pack.living()[0]
	ghoul.set_physics_process(false)
	var shot := false
	for turn in 24:
		var spot := tree.position + Vector3.RIGHT.rotated(Vector3.UP, tree.branch_yaw() + turn * TAU / 24.0) * 38.0
		spot.y = tree.ground_height(spot)
		if _is_clear(_player.eye_position(), spot + Vector3.UP * 1.0):
			ghoul.global_position = spot
			ghoul.reset_physics_interpolation()
			await _wait(4)
			var before := ghoul.health.current
			_look_at(spot + Vector3.UP * 1.05)
			await _fire()
			shot = ghoul.health.current < before
			break
	_check("he hits a ghoul 38 m away from up there", shot)
	# And one right under him.
	var foot := tree.spot_position(0)
	ghoul.global_position = foot
	ghoul.reset_physics_interpolation()
	await _wait(30)
	var health := ghoul.health.current
	_look_at(foot + Vector3.UP * 1.0)
	await _fire()
	_check("and one at the foot of the tree", ghoul.health.current < health)
	ghoul.global_position = _main.get_node("Villa").random_spot()
	ghoul.set_physics_process(true)
	_input.aim = false
	_player.climber.climb_down()
	await _until(func() -> bool: return _player.climber.tree == null, 5.0)


func _test_siege(tree: ClimbTree) -> void:
	await _climb(tree)
	_clock.advance(fposmod(21.0 - _clock.hour, 24.0))
	_blows = 0
	var ghouls := _pack.living()
	for i in ghouls.size():
		ghouls[i].marches = false
		_place_near(ghouls[i], tree, i)
	var hits := [0]
	var lowest := [1.0]
	tree.struck.connect(func(grip: float) -> void:
		hits[0] += 1
		lowest[0] = minf(lowest[0], grip))
	var at_tree := func() -> int: return ghouls.filter(func(m: Monster) -> bool: return m.is_attacking_tree()).size()
	await _until(func() -> bool: return at_tree.call() >= ghouls.size() - 1, 20.0)
	_check("by night they gather and hit the tree (%d of %d)" % [at_tree.call(), ghouls.size()], at_tree.call() >= ghouls.size() - 1)
	_check("they hunt him, but cannot reach him", ghouls.all(func(m: Monster) -> bool: return m.is_hunting()) and _blows == 0)
	var health := _player.health.current
	await _until(func() -> bool: return _player.climber.tree == null, 40.0)
	_check("after %d hits he loses his hold" % hits[0], _player.climber.tree == null and hits[0] == roundi(_forest.config.hits_to_fall))
	await _until(func() -> bool: return _player.is_on_floor() and _blows > 0, 4.0)
	_check("the fall hurts (%.0f)" % (health - _player.health.current), health - _player.health.current >= _player.config.fall_damage - 1.0)
	_check("he lands clear of the trunk", _player.global_position.distance_to(tree.global_position) > 3.0)
	_player.health.setup(100000.0)
	_blows = 0
	await _until(func() -> bool: return _blows > 0, 8.0)
	_check("and then they get him", _blows > 0)
	_check("the tree is forgotten", ghouls.all(func(m: Monster) -> bool: return not m.is_attacking_tree()))


## At dawn they go home, wherever he sits.
func _test_dawn(tree: ClimbTree) -> void:
	for ghoul in _pack.living():
		ghoul.rush_from(_main.get_node("Villa").random_spot())
	await _climb(tree)
	var ghouls := _pack.living()
	for i in ghouls.size():
		_place_near(ghouls[i], tree, i)
	await _until(func() -> bool: return ghouls.any(func(m: Monster) -> bool: return m.is_attacking_tree()), 15.0)
	_check("they attack the next tree too", ghouls.any(func(m: Monster) -> bool: return m.is_attacking_tree()))
	_clock.advance(fposmod(7.0 - _clock.hour, 24.0))
	await _wait(180)
	_check("by day they leave him alone and go home", ghouls.all(func(m: Monster) -> bool: return not m.is_hunting()))
	var held := tree.grip()
	await _wait(60 * 12)
	_check("his hold comes back (%.2f, %.2f)" % [held, tree.grip()], tree.grip() > 0.99)


func _place_near(ghoul: Monster, tree: ClimbTree, i: int) -> void:
	var map: RID = _forest.get_world_3d().navigation_map
	var spot := tree.position + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6.0) * 14.0
	spot.y = tree.ground_height(spot)
	ghoul.rush_from(NavigationServer3D.map_get_closest_point(map, spot))


func _walk_up(tree: ClimbTree) -> void:
	_player.position = tree.foot_spot(1.0) + Vector3.UP * 0.1
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await _wait(10)


func _climb(tree: ClimbTree) -> void:
	await _walk_up(tree)
	_input.queue_interact()
	await _until(func() -> bool: return _player.is_perched(), 6.0)


func _fire() -> void:
	await _wait(3)
	_input.fire = true
	await _wait(2)
	_input.fire = false
	await _wait(20)


func _is_clear(from: Vector3, to: Vector3) -> bool:
	return _forest.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()


func _look_at(point: Vector3) -> void:
	var gap := (point - _player.eye_position()).normalized()
	_rig.pitch = asin(gap.y)
	_rig.yaw = atan2(-gap.x, -gap.z)


func _until(done: Callable, seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		if done.call():
			return
		await physics_frame


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
