extends SceneTree
## Headless check of Stage 1: who attacks on each night, that no more than 25
## monsters live at once, and what the bats and the Giant Bat do.
## Run: godot --headless --fixed-fps 60 --script res://tests/nights_test.gd
## Add "-- plans" or "-- bats" to run one part.

const FAR := Vector3(30, 1, -60)
const BALCONY := Vector3(0, 3.5, 6.4)
const LIVING_ROOM := Vector3(-1.5, 0.5, 0.5)
# All attackers of each night, bosses not counted, as in GAME_PLAN.md.
const TOTALS: Array[int] = [10, 13, 13, 15, 15, 23, 20]

var _clock: GameClock
var _player: Player
var _house: House
var _pack: VillaMonsters
var _main: Node
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(6)
	Game.use_folder("user://test_nights_%d/" % OS.get_process_id())
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	current_scene = _main
	_clock = _main.get_node("Clock")
	_player = _main.get_node("Player")
	_house = _main.get_node("House")
	_pack = _main.get_node("VillaMonsters")
	var input := PlayerInput.new()
	_player.add_child(input)
	_player.input = input
	while not _pack.is_ready:
		await physics_frame
	var parts := {"plans": [_test_plans, _test_day_kills], "bats": [_test_bats, _test_roof, _test_balcony, _test_giant_bat]}
	var chosen := OS.get_cmdline_user_args()
	for part: String in parts:
		if chosen.is_empty() or part in chosen:
			for test: Callable in parts[part]:
				await test.call()
	Game.forget_folder()
	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _test_plans() -> void:
	var bosses: Array[int] = []
	var most := 0
	for night in range(1, 8):
		_clock.day = night
		_clock.hour = 5.9
		_pack._refill()
		await _wait(2)
		most = maxi(most, _pack.living().size())
		_pack._gather_attack()
		await _wait(2)
		var count := _pack.attackers().size() - (1 if _pack.boss != null else 0)
		if count != TOTALS[night - 1]:
			_check("night %d has %d attackers, not %d" % [night, TOTALS[night - 1], count], false)
		most = maxi(most, _pack.living().size())
		if _pack.boss != null:
			bosses.append(night)
		if night == 2:
			var round_about := _pack.attackers().filter(func(monster: Monster) -> bool: return monster.march_via != Vector3.INF)
			_check("on night 2 some come from the other side (%d)" % round_about.size(), round_about.size() in range(4, 9))
	_check("every night has the attackers of the plan", _failures == 0)
	_check("nights 3, 5 and 7 have a boss", bosses == [3, 5, 7])
	_check("never more than 25 monsters (%d)" % most, most <= 25)
	_check("in Free Roam the last nights come round again", _pack.config.plan_on(8) == _pack.config.nights[3] \
			and _pack.config.plan_on(12) == _pack.config.nights[3] and _pack.config.plan_on(11) == _pack.config.nights[6])


func _test_day_kills() -> void:
	_clock.sleep_until_morning()
	_clock.day = 1
	_pack._refill()
	await _wait(2)
	for monster in _pack.attackers().slice(0, 8):
		_kill(monster)
	await _wait(2)
	_pack._gather_attack()
	_check("killing 8 of 10 by day spares him 3, no more (%d left)" % _pack.attackers().size(), _pack.attackers().size() == 7)


func _test_bats() -> void:
	await _put(FAR)
	_player.health.setup(100000.0)
	while not _clock.is_night():
		_clock.skip_to_next_phase()
	await _wait(5)
	_keep_only(&"bat", 2)
	var bat: Monster = _pack.attackers()[0]
	_check("a bat has 100 health and gives 25 XP and 5 coins",
			bat.health.max_health == 100.0 and bat.config.xp == 25 and bat.config.coins == 5)
	_pack.rush_house(Vector2(30, 35))
	await _wait(30)
	_check("it flies (%.1f m up)" % _height(bat), _height(bat) > 3.0)
	var full := _house.health.current
	_check("it dives at the house", await _until(func() -> bool: return _house.health.current < full, 40.0))
	_check("and stays in the air", await _until(func() -> bool: return _height(bat) > 3.0, 10.0))


func _test_roof() -> void:
	await _put(LIVING_ROOM)
	_player.health.setup(100000.0)
	await _wait(60 * 20)
	_check("under the roof no bat can bite him", _player.health.current >= _player.health.max_health)


func _test_balcony() -> void:
	await _put(BALCONY)
	_player.health.setup(100000.0)
	_check("on the balcony they do", await _until(func() -> bool: return _player.health.current < 100000.0, 30.0))
	var tree: ClimbTree = _main.get_node("Forest").climb_trees[0]
	await _put(tree.seat.global_position)
	_player.set_physics_process(false)
	_player.health.setup(100000.0)
	for monster in _pack.attackers():
		monster.global_position = _player.global_position + Vector3(8, 6, 8)
	_check("and high up in a tree", await _until(func() -> bool: return _player.health.current < 100000.0, 40.0))
	_player.set_physics_process(true)


func _test_giant_bat() -> void:
	await _put(BALCONY)
	_player.health.setup(100000.0)
	for monster in _pack.living():
		_kill(monster)
	_clock.sleep_until_morning()
	await _wait(3)
	_clock.day = 3
	while not _clock.is_night():
		_clock.skip_to_next_phase()
	await _wait(5)
	var boss := _pack.boss as Bat
	_check("the Giant Bat comes on night 3", boss != null and boss.config.is_boss and boss.health.max_health == 1500.0)
	for monster in _pack.living():
		if monster != boss:
			_kill(monster)
	boss.rush_from(boss.starting_place(Vector3(0, 0, 30)))
	var box: Hurtbox = boss.get_node("Body").weak_box
	_check("its chest is hidden while it flies", box.collision_layer == 0 and not boss.is_diving())
	_check("it dives at the balcony", await _until(func() -> bool: return boss.is_diving(), 40.0))
	await _wait(3)
	_check("then its chest glows and can be hit for triple damage", box.collision_layer != 0 and box.multiplier == 3.0)
	_check("it strikes Alex", await _until(func() -> bool: return _player.health.current < 100000.0, 20.0))
	var before := _player.progress.coins
	_kill(boss)
	await _wait(3)
	_check("it pays 100 coins", _player.progress.coins - before == 100)


## Leaves only this many attackers of one kind.
func _keep_only(id: StringName, count: int) -> void:
	for monster in _pack.living():
		if monster.config.id == id and count > 0 and monster.marches:
			count -= 1
		else:
			_kill(monster)


func _kill(monster: Monster) -> void:
	monster.health.lose(100000.0)


func _height(monster: Monster) -> float:
	return monster.global_position.y - _main.get_node("TestGround").height_at(monster.global_position.x, monster.global_position.z)


func _put(place: Vector3) -> void:
	_player.global_position = place
	_player.velocity = Vector3.ZERO
	await _wait(5)


func _until(done: Callable, seconds: float) -> bool:
	for i in roundi(seconds * 60.0):
		if done.call():
			return true
		await physics_frame
	return done.call()


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _check(what: String, passed: bool) -> void:
	print(("ok    " if passed else "FAIL  ") + what)
	if not passed:
		_failures += 1
