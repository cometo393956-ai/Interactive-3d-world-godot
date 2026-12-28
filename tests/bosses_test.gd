extends SceneTree
## Headless check of Stage 3: vampires, ghosts, the Stone Brute, the Vampire
## Lord, the new guns and the special nights.
## Run: godot --headless --fixed-fps 60 --script res://tests/bosses_test.gd
## Add "-- monsters", "-- bosses" or "-- guns" to run one part.

const OPEN_SNOW := Vector3(30, 1, -60)
const LIVING_ROOM := Vector3(-1.5, 0.5, 0.5)
const TOUGH := 100000.0

var _main: Node
var _clock: GameClock
var _player: Player
var _house: House
var _pack: VillaMonsters
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(4)
	Game.use_folder("user://test_bosses_%d/" % OS.get_process_id())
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
	_player.health.setup(TOUGH)
	var parts := {"monsters": [_test_vampire, _test_ghost, _test_ghost_and_house, _test_weather],
			"bosses": [_test_brute, _test_lord], "guns": [_test_storm, _test_longrifle, _test_launcher, _test_upgrades]}
	var chosen := OS.get_cmdline_user_args()
	for part: String in parts:
		if chosen.is_empty() or part in chosen:
			for test: Callable in parts[part]:
				await test.call()
	Game.forget_folder()
	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _test_vampire() -> void:
	await _night(4)
	_check("vampires come on night 4", _count(&"vampire") == 3)
	_empty()
	await _put(OPEN_SNOW)
	var vampire := _spawn(&"vampire", OPEN_SNOW + Vector3(16, 0, 0)) as Vampire
	_check("a vampire has 300 health and gives 75 XP and 20 coins",
			vampire.health.max_health == 300.0 and vampire.config.xp == 75 and vampire.config.coins == 20)
	_check("it hunts Alex on sight", await _until(func() -> bool: return vampire.is_hunting(), 5.0))
	var top := [0.0]
	var watch := func() -> bool:
		top[0] = maxf(top[0], Vector2(vampire.velocity.x, vampire.velocity.z).length())
		return _player.health.current < TOUGH
	vampire.health.lose(100.0)
	_check("it reaches and strikes him", await _until(watch, 15.0))
	_check("it rushes faster than he can run (%.1f m/s)" % top[0], top[0] > 8.0)
	_check("its blow heals it", vampire.health.current > 200.0)
	_empty()


func _test_ghost() -> void:
	await _night(6)
	_check("night 6 has 4 vampires and 4 ghosts", _count(&"vampire") == 4 and _count(&"ghost") == 4)
	_empty()
	await _put(OPEN_SNOW)
	var ghost := _spawn(&"ghost", OPEN_SNOW + Vector3(0, 0, 20)) as Ghost
	_check("a ghost has 250 health and gives 75 XP and 20 coins",
			ghost.health.max_health == 250.0 and ghost.config.xp == 75 and ghost.config.coins == 20)
	var before := _player.health.current
	_check("its wisps hit Alex from afar", await _until(func() -> bool: return _player.health.current < before, 25.0))
	var gap := ghost.global_position.distance_to(_player.global_position)
	_check("it keeps its distance (%.1f m)" % gap, gap > 7.0)
	var ground: float = _main.get_node("TestGround").height_at(ghost.global_position.x, ghost.global_position.z)
	_check("it floats", ghost.global_position.y - ground > 0.2)
	ghost.health.lose(1000.0)
	await _wait(200)
	_check("it melts away", not is_instance_valid(ghost))


func _test_ghost_and_house() -> void:
	await _put(LIVING_ROOM)
	var ghost := _spawn(&"ghost", _house.global_position + Vector3(4, 0, 26)) as Ghost
	ghost.marches = true
	var full := _house.health.current
	_check("a ghost throws at the house when Alex is inside", await _until(func() -> bool: return _house.health.current < full, 30.0))
	_check("and does not come in", not _house.is_inside(ghost.global_position))
	_empty()


func _test_weather() -> void:
	var weather: Weather = _main.get_node("Weather")
	var expected := {2: NightPlan.Event.FOG, 4: NightPlan.Event.BLIZZARD, 6: NightPlan.Event.BLOOD_MOON, 7: NightPlan.Event.NONE}
	for night: int in expected:
		weather.strength = 0.0
		await _night(night)
		weather.strength = 1.0 if expected[night] != NightPlan.Event.NONE else 0.0
		await _wait(60)
		_check("night %d has the right weather" % night, weather.event == expected[night])
		var one := _pack.living()[0]
		match night:
			2: _check("in fog they see less, and it is hazier", one.sight_scale < 1.0 and weather.haze() > 0.0)
			4: _check("in the blizzard the wind blows and they see less", one.sight_scale < 0.8 and weather.storm() == 1.0)
			6: _check("under the blood moon they are faster", one.haste > 1.1 and one.speed_scale() > 1.1)
			7: _check("the last night is a normal one", one.haste == 1.0 and one.sight_scale == 1.0)
	_empty()


func _test_brute() -> void:
	await _put(LIVING_ROOM)
	await _night(5)
	var boss := _pack.boss
	_check("the Stone Brute comes on night 5 and gives 600 XP", boss is StoneBrute and boss.config.xp == 600)
	_empty(boss)
	boss.rush_from(boss.starting_place(_house.global_position + Vector3(0, 0, 22)))
	var full := _house.health.current + _house.door.health.current
	var broken := func() -> bool: return _house.health.current + _house.door.health.current < full - 50.0
	_check("it smashes the house", await _until(broken, 60.0))
	var weak: Hurtbox = boss.get_node("Body").weak_box
	_check("its back takes triple damage, its front little", weak.multiplier == 3.0 and boss.get_node("Body/BodyHurtbox").multiplier < 1.0)
	_check("the crystals are on its back", boss.to_local(weak.global_position).z > 0.2)
	# A shot from behind lands on the crystals, one from ahead does not.
	await _wait(3)
	var behind := _aim_at(boss, 1.0)
	_check("a shot from behind finds them", behind == weak)
	_check("a shot from ahead does not", _aim_at(boss, -1.0) != weak)
	_empty()


func _test_lord() -> void:
	await _put(OPEN_SNOW)
	await _night(7)
	var boss := _pack.boss as VampireLord
	_check("the Vampire Lord comes on night 7 and gives 1200 XP", boss != null and boss.config.xp == 1200)
	_empty(boss)
	var start := OPEN_SNOW + Vector3(24, 0, 0)
	start.y = _main.get_node("TestGround").height_at(start.x, start.z)
	boss.rush_from(start)
	var heart: Hurtbox = boss.get_node("Body").weak_box
	await _wait(10)
	_check("his heart is hidden", not boss.shows_heart() and heart.collision_layer == 0)
	boss.health.lose(1000.0)
	var before := _player.health.current
	_check("he hurts Alex", await _until(func() -> bool: return _player.health.current < before, 20.0))
	_player.set_physics_process(false)
	_check("he feeds", await _until(func() -> bool: return boss.is_feeding(), 30.0))
	var hurt := boss.health.current
	_check("then he is healed and his heart glows", await _until(func() -> bool: return boss.shows_heart() and not boss.is_feeding(), 5.0) \
			and boss.health.current > hurt)
	await _wait(3)
	_check("now his heart can be hit for triple damage", heart.collision_layer != 0 and heart.multiplier == 3.0)
	boss._cast_wait = 0.0
	for turn in 12: # Where no tree stands between them.
		boss.global_position = _player.global_position + Vector3(14, 0, 0).rotated(Vector3.UP, turn * TAU / 12.0)
		await _wait(1)
		if boss._has_clear_line():
			break
	var bolts := func() -> bool: return _pack.find_children("*", "Missile", true, false).size() > 0
	_check("he throws blood from afar", await _until(bolts, 5.0))
	_player.set_physics_process(true)
	await _put(LIVING_ROOM)
	_check("the heart stops glowing", await _until(func() -> bool: return not boss.shows_heart(), 30.0))
	_empty()


func _test_storm() -> void:
	await _take(&"storm_repeater")
	var line: Array[Monster] = []
	for i in 3:
		line.append(_spawn(&"ghoul", OPEN_SNOW + Vector3(i * 2.0, 0, -8), true))
	var far := _spawn(&"ghoul", OPEN_SNOW + Vector3(25, 0, -8), true)
	await _wait(5)
	var arcs := [0]
	var count := func(_from: Vector3, _to: Vector3) -> void: arcs[0] += 1
	_player.gun.arced.connect(count)
	_shoot_at(line[0])
	_player.gun.arced.disconnect(count)
	_check("lightning jumps to two more", arcs[0] == 2 and line[1].health.current < 200.0 and line[2].health.current < 200.0)
	_check("but not to one far away", far.health.current == 200.0)
	_check("the first is hurt more than the others", line[0].health.current < line[1].health.current)
	var had := _player.bag.crystals
	_player.gun.ammo = 0
	_player.gun._finish_reload()
	_check("one crystal loads two shots", _player.gun.ammo == 40 and had - _player.bag.crystals == 20)
	_empty()


func _test_longrifle() -> void:
	await _take(&"light_longrifle")
	var config := _player.gun.config
	_check("the Longrifle has a scope", config.has_scope and config.aim_field_of_view < 25.0)
	var ghoul := _spawn(&"ghoul", OPEN_SNOW + Vector3(0, 0, -10), true)
	var bat := _spawn(&"giant_bat", OPEN_SNOW + Vector3(40, 0, -10), true)
	ghoul.health.setup(5000.0)
	await _wait(5)
	_player.gun._strike_body(ghoul, 100.0, Vector3.FORWARD, 0.0, ghoul.global_position)
	_player.gun._strike_body(bat, 100.0, Vector3.FORWARD, 0.0, bat.global_position)
	var undead := 5000.0 - ghoul.health.current
	var alive := bat.health.max_health - bat.health.current
	_check("it hurts the undead much more (%.0f and %.0f)" % [undead, alive], undead > alive * 1.8)
	_empty()


func _test_launcher() -> void:
	await _take(&"rune_launcher")
	var near: Array[Monster] = []
	for i in 3:
		near.append(_spawn(&"ghoul", OPEN_SNOW + Vector3(i * 1.8, 0, -14), true))
	for ghoul in near:
		ghoul.health.setup(1000.0)
	await _wait(5)
	var before := _player.health.current
	_player.gun._explode(near[1].global_position + Vector3.UP)
	_check("a rune hurts everybody around", near.all(func(ghoul: Monster) -> bool: return ghoul.health.current < 1000.0))
	_check("the middle one the most", near[1].health.current < near[0].health.current)
	_check("not Alex when he stands back", _player.health.current == before)
	_player.gun._explode(_player.global_position + Vector3(0, 1, -1))
	_check("but he is hurt when he stands close", _player.health.current < before)
	_empty()


func _test_upgrades() -> void:
	var gun := _player.bag.all_guns[0]
	_player.gun.equip(gun)
	var plain := _player.gun.body_damage()
	var shots := _player.gun.magazine_size()
	_player.bag.upgrade(gun)
	_check("an upgrade adds damage and shots", is_equal_approx(_player.gun.body_damage(), plain * (1.0 + gun.damage_per_upgrade)) \
			and _player.gun.magazine_size() > shots)
	var shop: ShopConfig = load("res://data/config/shop.tres")
	_check("Elira sells two upgrades for 75 and 150", shop.sells_upgrades and shop.upgrade_prices == [75, 150])
	var prices := shop.guns.map(func(one: GunConfig) -> int: return one.price)
	_check("and the guns for 150, 350 and 500", prices.slice(1) == [150, 350, 500])


## What a shot at the height of its weak point hits. side: 1 from behind.
func _aim_at(boss: Monster, side: float) -> Object:
	var weak: Hurtbox = boss.get_node("Body").weak_box
	var at := weak.global_position
	var from := at + boss.global_basis.z * 8.0 * side
	var query := PhysicsRayQueryParameters3D.create(from, at, 4)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	return root.world_3d.direct_space_state.intersect_ray(query).get("collider")


func _take(id: StringName) -> void:
	await _put(OPEN_SNOW)
	for gun in _player.bag.all_guns:
		if gun.id == id:
			_player.bag.add_gun(gun)
			_player.gun.equip(gun)
			_player.gun.load_new(gun)
	_player.bag.crystals = 500
	await _wait(5)


func _shoot_at(monster: Monster) -> void:
	var chest: Vector3 = monster.get_node("Body/BodyHurtbox").global_position
	var hit := Hit.new()
	hit.position = chest
	_player.gun._hit(monster.get_node("Body/BodyHurtbox"), chest, Vector3.FORWARD)
	_player.gun._jump_on(monster, chest)


func _night(night: int) -> void:
	_clock.day = night - 1
	_clock.sleep_until_morning()
	await _wait(3)
	_clock.day = night
	_pack._refill()
	while not _clock.is_night():
		_clock.skip_to_next_phase()
	await _wait(5)


func _spawn(id: StringName, at: Vector3, stays := false) -> Monster:
	var place := Vector3(at.x, _main.get_node("TestGround").height_at(at.x, at.z), at.z)
	var monster := _pack._spawn(load("res://data/monsters/%s.tres" % id), place)
	if stays:
		monster.set_physics_process(false)
	return monster


func _count(id: StringName) -> int:
	return _pack.attackers().filter(func(monster: Monster) -> bool: return monster.config.id == id).size()


func _empty(but: Monster = null) -> void:
	for monster in _pack.living():
		if monster != but:
			_pack._all.erase(monster)
			monster.queue_free()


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
