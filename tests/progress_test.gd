extends SceneTree
## Headless check of Stage 1: levels, coins, hunger, food, the bag, ammo,
## armour, Elira's shop, the Frost Shotgun, the grade and the autosave.
## Run: godot --headless --fixed-fps 60 --script res://tests/progress_test.gd

var _main: World
var _player: Player
var _input: PlayerInput
var _progress: Progress
var _bag: Bag
var _shop: ShopScreen
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(4)
	Game.use_folder("user://test_progress_%d/" % OS.get_process_id())
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	current_scene = _main
	_player = _main.get_node("Player")
	_progress = _player.progress
	_bag = _player.bag
	_shop = _main.get_node("ShopScreen")
	_input = PlayerInput.new()
	_player.add_child(_input)
	_player.input = _input
	while not _main.get_node("VillaMonsters").is_ready:
		await physics_frame

	await _test_levels()
	await _test_hunger()
	await _test_food()
	await _test_ammo()
	await _test_armour()
	await _test_shop()
	await _test_shotgun()
	_test_grade()
	await _test_save()
	Game.forget_folder()
	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _test_levels() -> void:
	_check("he starts at level 1 with 200 health and 50 coins",
			_progress.level == 1 and _player.health.max_health == 200.0 and _progress.coins == 50)
	_check("a plain shot does 50, a headshot 100", _player.gun.body_damage() == 50.0 and _player.gun.config.headshot_multiplier == 2.0)
	_progress.add_xp(199)
	_check("199 XP is not enough", _progress.level == 1)
	_progress.add_xp(1)
	_check("200 XP is level 2: 50 more health, 5% more damage", _progress.level == 2 and _progress.xp == 0 \
			and _player.health.max_health == 250.0 and is_equal_approx(_player.gun.body_damage(), 52.5))
	_progress.add_xp(325 + 450 + 10)
	_check("a lot of XP gives more levels at once", _progress.level == 4 and _progress.xp == 10)
	var total := 0
	for step in _progress.config.xp_for_next:
		total += step
	_check("6300 XP lead to level 10", total == 6300)
	_progress.add_xp(10000)
	_check("level 10 is the highest", _progress.level == 10 and _progress.xp == 0 and _player.health.max_health == 650.0)
	var ghoul: MonsterConfig = load("res://data/monsters/ghoul.tres")
	var coins := _progress.coins
	_main.get_node("Exam").reward(ghoul)
	_check("a ghoul pays 10 coins", _progress.coins == coins + 10 and ghoul.xp == 50 and ghoul.max_health == 200.0)


func _test_hunger() -> void:
	var hunger := _player.hunger
	hunger.fullness = 1.0
	await _wait(600)
	_check("a full bar lasts 30 minutes", is_equal_approx(snappedf((1.0 - hunger.fullness) * 1800.0, 0.1), 10.0))
	hunger.fullness = 0.15
	_check("below 20% it warns", hunger.is_low())
	hunger.fullness = 0.0
	_player.health.current = 500.0
	await _wait(60 * 10)
	var lost := 500.0 - _player.health.current
	_check("at zero he loses 1%% a second and does not recover (%.0f in 10 s)" % lost, absf(lost - 65.0) < 2.0)
	hunger.fullness = 0.5
	var before := _player.health.current
	await _wait(60)
	_check("with food he recovers again", _player.health.current > before)
	hunger.fullness = 1.0
	hunger.sleep()
	_check("sleeping uses only a little", hunger.fullness > 0.9 and hunger.fullness < 1.0)


func _test_food() -> void:
	var hunger := _player.hunger
	_player.health.current = 300.0
	hunger.fullness = 0.1
	for id: StringName in [&"rice", &"milk", &"fruit", &"soup", &"honey", &"meat", &"potion"]:
		_bag.add(id)
	_check("rice fills a third", _bag.use(&"rice") and absf(hunger.fullness - 0.433) < 0.01)
	_check("eaten is gone", _bag.count(&"rice") == 0 and not _bag.use(&"rice"))
	var before := _player.health.current
	_bag.use(&"milk")
	_check("milk heals 25", is_equal_approx(_player.health.current, before + 25.0))
	_bag.use(&"fruit")
	_check("the fruit basket heals 50", is_equal_approx(_player.health.current, before + 75.0))
	_bag.use(&"soup")
	_player.health.lose(1.0)
	before = _player.health.current
	_player.take_hit(Hit.new()) # No natural healing for a while now.
	await _wait(120)
	_check("the soup heals slowly", _player.health.current > before)
	var damage := _player.gun.body_damage()
	_bag.use(&"meat")
	_check("meat gives 10% more damage", is_equal_approx(_player.gun.body_damage(), damage * 1.1))
	_bag.use(&"honey")
	_check("honey makes him faster", _player.effects.speed_scale() > 1.0)
	_check("both for two minutes", absf(_player.effects.seconds_left(Effects.Kind.SPEED) - 120.0) < 1.0)
	_player.effects.clear()
	_player.health.current = _player.health.max_health
	_check("a potion is not wasted when he is healthy", not _bag.use(&"potion") and _bag.count(&"potion") == 1)
	_player.health.current = 300.0
	_bag.add(&"rice")
	hunger.fullness = 0.2
	_input.queue_food()
	_input.queue_potion()
	await _wait(3)
	_check("the quick keys eat and drink", hunger.fullness > 0.5 and _player.health.current >= 440.0 and _bag.count(&"potion") == 0)


func _test_ammo() -> void:
	var gun := _player.gun
	_bag.crystals = 4
	gun.ammo = 1
	_input.queue_reload()
	await _wait(roundi(gun.config.reload_time * 60.0) + 10)
	_check("a reload takes crystals from the bag", gun.ammo == 5 and _bag.crystals == 0)
	gun.ammo = 0
	var dry := [0]
	gun.ran_dry.connect(func() -> void: dry[0] += 1)
	_input.fire = true
	await _wait(20)
	_input.fire = false
	_check("without crystals the gun stays empty", gun.ammo == 0 and dry[0] > 0 and not gun.is_reloading())


func _test_armour() -> void:
	_player.health.current = 600.0
	var hit := Hit.new()
	hit.damage = 100.0
	_player.take_hit(hit)
	_check("without armour he takes it all", is_equal_approx(_player.health.current, 500.0))
	_bag.add(&"armour")
	hit = Hit.new()
	hit.damage = 100.0
	_player.take_hit(hit)
	_check("armour takes 20% away", is_equal_approx(_player.health.current, 420.0))


func _test_shop() -> void:
	var shop: Shop = _main.get_node("Shop")
	var clock: GameClock = _main.get_node("Clock")
	_player.global_position = shop.to_global(Vector3(0, 0.3, 3.2))
	_player.velocity = Vector3.ZERO
	await _wait(20)
	_check("Elira is there by day, and he can talk to her", shop.is_open and _player.interactor.target != null)
	_input.queue_interact()
	await _wait(5)
	_check("E opens the shop and stops the world", _shop.is_open and paused)
	var shotgun: GunConfig = load("res://data/guns/frost_shotgun.tres")
	_progress.coins = 200
	_shop._buy_gun(shotgun)
	_check("the Frost Shotgun costs 150", _progress.coins == 50 and _bag.has_gun(shotgun))
	_shop._buy_item(_bag.catalog.find(&"crystals"))
	_check("15 crystals cost 10", _progress.coins == 40 and _bag.crystals == 15)
	_shop._buy_item(_bag.catalog.find(&"armour"))
	_check("he cannot buy what he cannot pay", _progress.coins == 40)
	_shop.close()
	await _wait(3)
	_check("the world goes on", not paused and not _shop.is_open)
	while clock.phase == GameClock.Phase.DAY:
		clock.skip_to_next_phase()
	await _wait(5)
	_check("in the evening she closes", not shop.is_open and not _player.interactor.target.is_usable)
	clock.sleep_until_morning()
	await _wait(5)
	_check("and opens in the morning", shop.is_open)


func _test_shotgun() -> void:
	var gun := _player.gun
	_bag.crystals = 100
	_input.queue_gun(2)
	await _wait(30)
	_check("key 2 takes the Frost Shotgun, loaded", gun.config.id == &"frost_shotgun" and gun.ammo == gun.config.magazine_size)
	var target: Target = load("res://scenes/targets/target.tscn").instantiate()
	target.config = load("res://data/targets/still.tres")
	target.position = Vector3(3, 0, 18)
	_main.add_child(target)
	target.health.setup(5000.0) # Enough to count every pellet.
	_player.global_position = Vector3(3, 0.1, 14)
	await _wait(20)
	var hits: Array[Hit] = []
	var shots := []
	gun.hit_landed.connect(func(hit: Hit) -> void: hits.append(hit))
	gun.shot_done.connect(func(hit_a_body: bool) -> void: shots.append(hit_a_body))
	var rig: CameraRig = _player.get_node("CameraRig")
	_input.aim = true
	await _wait(25)
	for i in 6: # The camera moves as it turns, so close in on the target.
		var way := (target.global_position + Vector3.UP * 1.1 - rig.camera.global_position).normalized()
		rig.yaw = atan2(-way.x, -way.z)
		rig.pitch = asin(way.y)
		await physics_frame
		await process_frame
	_input.fire = true
	await _wait(5)
	_input.fire = false
	await _wait(10)
	_check("up close most pellets hit (%d)" % hits.size(), hits.size() >= 5)
	_check("but it is one shot, and a hit", shots == [true])
	_check("the pellets slow what they hit", not hits.is_empty() and hits[0].slow_seconds > 0.0)
	_input.aim = false
	target.queue_free()
	_input.queue_gun(1)
	await _wait(30)
	_check("key 1 takes the Ember Rifle again", gun.config.id == &"ember_rifle")


func _test_grade() -> void:
	var exam: Exam = _main.get_node("Exam")
	exam.from_save({"shots": 100, "hits": 75, "headshots": 0, "kills": 0, "deaths": 0, "dawns": [1.0, 1.0]})
	var grade := exam.grade()
	_check("75% hits, a whole house and no death make 100", grade.total == 100 and grade.words == "Excellent!" and grade.claps)
	exam.from_save({"shots": 100, "hits": 50, "headshots": 0, "kills": 0, "deaths": 1, "dawns": [1.0, 0.5]})
	grade = exam.grade()
	_check("less of each makes 65", grade.accuracy == 40 and grade.house == 15 and grade.life == 10 and grade.total == 65)
	_check("her words fit the grade", exam.words_for(91) == "Excellent!" and exam.words_for(90) == "Well done." \
			and exam.words_for(70) == "Well done." and exam.words_for(69) == "You passed, but keep practising.")


func _test_save() -> void:
	_player.hunger.fullness = 0.6
	_bag.items.clear()
	_bag.add(&"meat", 3)
	_bag.crystals = 77
	_progress.coins = 123
	Game.keeps_files = true
	_main.keep_morning()
	var saved := _main.saved_nodes().map(func(node: Node) -> String: return node.save_key())
	_check("everything has its own place in the file", saved.size() >= 5 and saved.size() == saved.reduce(
			func(seen: Dictionary, key: String) -> Dictionary: seen[key] = true; return seen, {}).size())
	_bag.items.clear()
	_bag.crystals = 0
	_progress.coins = 0
	_progress.level = 1
	_player.hunger.fullness = 0.0
	Game.morning = Game._read(Game.FILES[Game.Mode.STORY])
	Game.restore_morning(_main.saved_nodes())
	_check("the file brings back coins, level, items and hunger", _progress.coins == 123 and _progress.level == 10 \
			and _bag.count(&"meat") == 3 and _bag.crystals == 77 and is_equal_approx(_player.hunger.fullness, 0.6))
	_check("and the guns", _bag.owned_guns().size() == 2 and _player.gun.config.id == &"ember_rifle")


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _check(what: String, passed: bool) -> void:
	print(("ok    " if passed else "FAIL  ") + what)
	if not passed:
		_failures += 1
