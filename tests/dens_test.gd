extends SceneTree
## Headless test of the caves and the villa's rooms: every one is entered,
## everything in it can be reached, its guards hunt and die, treasure is
## found once, and the way back leads out. Run:
## godot --headless --fixed-fps 60 --script res://tests/dens_test.gd
## Add "-- cave" or "-- villa" for one half of it.

const FOLDER := "user://test_dens/"

var _main: Node
var _dens: Dens
var _player: Player
var _clock: GameClock
var _exam: Exam
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.use_folder(FOLDER)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	current_scene = _main
	_dens = _main.get_node("Dens")
	_player = _main.get_node("Player")
	_clock = _main.get_node("Clock")
	_exam = _main.get_node("Exam")
	_player.health.setup(100000.0)
	await _wait(5)
	var part := OS.get_cmdline_user_args()
	_go_to(9.0)
	if part.is_empty() or "cave" in part:
		_test_mouths()
		for place in _dens.config.places:
			await _test_place(place)
		await _test_guards()
		await _test_treasure()
		await _test_dragon()
	if part.is_empty() or "villa" in part:
		await _test_portal()
		await _test_pages()
		await _test_saving()
	Game.forget_folder()
	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _test_mouths() -> void:
	var ground: TestGround = _main.get_node("TestGround")
	var limit := ground.config.size * 0.5 - (_main.get_node("CloudBorder") as CloudBorder).config.width - 10.0
	var caves := _dens.config.places.filter(func(place: DenConfig) -> bool: return place.plan.is_empty())
	_check("six caves", caves.size() == 6)
	_check("their mouths stand on flat ground, clear of the clouds", caves.all(func(place: DenConfig) -> bool:
		return absf(place.mouth.x) < limit and absf(place.mouth.y) < limit and ground.slope_at(place.mouth).y > 0.99))


func _test_place(place: DenConfig) -> void:
	await _dens.leave()
	var before := Time.get_ticks_msec()
	await _dens.enter(place)
	var den := _dens.den
	await _wait(20)
	print("      %s: %d guards, built and entered in %d ms" % [place.title, den.guards.size(), Time.get_ticks_msec() - before])
	_check("%s: Alex stands in it" % place.title, _player.is_on_floor() and den.is_open(_player.global_position))
	_check("%s: all guards are there" % place.title, den.guards.size() == place.guards.size())
	var here := _player.global_position
	var lost := den.guards.filter(func(guard: DenMonster) -> bool: return den.path(here, guard.global_position).is_empty())
	_check("%s: there is a way to every guard" % place.title, lost.is_empty())
	var things := den.find_children("*", "Interactable", true, false)
	var far := things.filter(func(thing: Interactable) -> bool:
		var way := den.path(here, thing.global_position)
		return way.is_empty() or _gap(way[-1], thing.global_position) > thing.radius)
	_check("%s: Alex can get to all %d things in it" % [place.title, things.size()], far.is_empty())
	_check("%s: they stand on its floor" % place.title, things.all(func(thing: Interactable) -> bool:
		return absf(den.to_local(thing.global_position).y - den.floor_at(_flat(den.to_local(thing.global_position)))) < 0.6))


func _test_guards() -> void:
	await _enter(&"goblin_tunnels")
	var den := _dens.den
	_player.is_crouching = true
	var calm := den.guards.all(func(guard: DenMonster) -> bool: return not guard.is_hunting())
	_check("nobody has noticed him at the way in", calm)
	var goblin := den.guards[0]
	_stand(den.path(_player.global_position, goblin.global_position)[-1] + Vector3.UP * 0.1)
	var woken := await _until(func() -> bool: return goblin.is_hunting(), 3.0)
	_check("a goblin sees him and hunts", woken)
	_check("and calls those close by", den.guards.filter(func(guard: DenMonster) -> bool: return guard.is_hunting()).size() > 1)
	var health := _player.health.current
	await _until(func() -> bool: return _player.health.current < health - 5.0, 8.0)
	_check("they hit him", _player.health.current < health - 5.0)
	# Back to the way in: they come after him, round every corner.
	_stand(den.to_global(den.start.origin))
	var last: DenMonster = den.guards[-1]
	last.wake()
	var came := await _until(func() -> bool: return last.global_position.distance_to(_player.global_position) < 4.0, 30.0)
	_check("the one from the last room finds the way to him", came)
	var kills := _exam.kills
	var coins := _player.progress.coins
	var xp := _all_xp()
	var count := den.guards.size()
	_kill(last)
	_check("a dead one gives 40 XP and 10 coins", _exam.kills == kills + 1 and _player.progress.coins == coins + 10 and _all_xp() == xp + 40)
	await _dens.leave()
	_check("outside the world is as before", _dens.den == null and _player.global_position.y < 60.0 and (_main.get_node("Snowfall") as Node3D).visible)
	await _enter(&"goblin_tunnels")
	_check("the dead stay dead today", _dens.den.guards.size() == count - 1)
	await _dens.leave()
	_next_morning()
	await _enter(&"goblin_tunnels")
	_check("and are back tomorrow", _dens.den.guards.size() == count)


func _test_treasure() -> void:
	await _enter(&"old_mine")
	_quiet()
	var chests := _dens.den.find_children("*", "Chest", true, false)
	var coins := _player.progress.coins
	(chests[0].get_node("Use") as Interactable).used.emit()
	_check("a chest gives coins (%d)" % (_player.progress.coins - coins), _player.progress.coins - coins >= 30)
	var veins := _dens.den.find_children("*", "GemVein", true, false)
	var vein: GemVein = veins[0]
	_stand(vein.to_global(Vector3(0, 0.2, 1.3)))
	(vein.get_node("Use") as Interactable).used.emit()
	_check("mining takes a moment", _player.bag.count(&"gem") == 0)
	await _wait(100)
	var gems := _player.bag.count(&"gem")
	_check("then he has gems (%d)" % gems, gems >= 2)
	_check("and Elira buys them", _player.bag.catalog.find(&"gem").sells_for > 0)
	await _enter(&"old_mine")
	_quiet()
	_check("the chest stays empty", (_dens.den.find_children("*", "Chest", true, false)[0].get_node("Use") as Interactable).prompt == "")
	_check("so does the vein", (_dens.den.find_children("*", "GemVein", true, false)[0].get_node("Use") as Interactable).prompt == "")
	for i in _dens.config.gem_days:
		_next_morning()
	await _enter(&"old_mine")
	_quiet()
	_check("after some days the gems have grown back", (_dens.den.find_children("*", "GemVein", true, false)[0].get_node("Use") as Interactable).prompt != "")


func _test_dragon() -> void:
	await _enter(&"dragon_cave")
	var dragon: BoneDragon = _dens.den.guards[0]
	var stand: PrizeStand = _dens.den.find_children("*", "PrizeStand", true, false)[0]
	await _wait(30)
	_check("the dragon guards the launcher", not (stand.get_node("Use") as Interactable).is_usable)
	var shown := [false]
	_dens.boss_woke.connect(func(_boss: DenMonster) -> void: shown[0] = true)
	_stand(dragon.global_position + (stand.global_position - dragon.global_position).normalized() * -9.0)
	_check("it wakes", await _until(func() -> bool: return dragon.is_hunting(), 4.0) and shown[0])
	var health := _player.health.current
	var burned := await _until(func() -> bool: return dragon._what == BoneDragon.Move.BREATHE and _player.health.current < health, 25.0)
	_check("its breath burns", burned)
	_stand(dragon.global_position + dragon.global_basis.z * 3.5)
	health = _player.health.current
	_check("and it bites", await _until(func() -> bool: return dragon._what == BoneDragon.Move.BITE and _player.health.current < health - 30.0, 12.0))
	var xp := _all_xp()
	_kill(dragon)
	_check("it is worth 300 XP", _all_xp() == xp + 300)
	await _wait(30)
	(stand.get_node("Use") as Interactable).used.emit()
	_check("now he can take the Rune Launcher", _player.bag.owned_guns().any(func(gun: GunConfig) -> bool: return gun.id == &"rune_launcher"))
	_next_morning()
	await _enter(&"dragon_cave")
	_check("the dragon never comes back", _dens.den.guards.is_empty())
	await _dens.leave()


func _test_portal() -> void:
	var pack: VillaMonsters = _main.get_node("VillaMonsters")
	while not pack.is_ready:
		await physics_frame
	await _enter(&"villa_rooms")
	var hall: VillaHall = _dens.den
	_check("the monster portal glows in the last room", hall.portal != null and not hall.portal.health.is_dead())
	var hit := Hit.new()
	hit.damage = 400.0
	hall.portal.take_hit(hit)
	_check("one blast is not enough", not _dens.is_portal_broken())
	hit.damage = 2000.0
	hall.portal.take_hit(hit)
	_check("it can be broken", _dens.is_portal_broken())
	await _dens.leave()
	var plan := pack.plan()
	_go_to(20.0)
	await _wait(5)
	var expected := plan.count() - roundi(plan.count() * 0.3)
	var coming := pack.attackers().filter(func(monster: Monster) -> bool: return monster != pack.boss).size()
	_check("tonight %d come instead of %d" % [coming, plan.count()], coming == expected)
	_next_morning()
	_check("in the morning it is whole again", not _dens.is_portal_broken())


func _test_pages() -> void:
	var found: Array[int] = []
	_dens.page_found.connect(func(number: int) -> void: found.append(number))
	var screen: PageScreen = _main.get_node("PageScreen")
	var before: int = _exam.grade().total
	for place in _dens.config.places:
		if place.page < 0:
			continue
		await _enter(place.id)
		_quiet()
		for page: LostPage in _dens.den.find_children("*", "LostPage", true, false):
			(page.get_node("Use") as Interactable).used.emit()
			_check("page %d can be read" % (found[-1] + 1), screen.is_open and _dens.config.page_texts[found[-1]].length() > 100)
			await _wait(2)
			screen.close()
	found.sort()
	_check("there are five lost pages", found == [0, 1, 2, 3, 4])
	var grade := _exam.grade()
	_check("each adds a point (%d, then %d)" % [before, grade.total], grade.pages == 5 and grade.total == mini(before + 5, 100))
	_exam.shots = 100
	_exam.hits = 100
	_check("never above 100", _exam.grade().total == 100)
	await _dens.leave()


func _test_saving() -> void:
	var data: Dictionary = JSON.parse_string(JSON.stringify(_dens.to_save()))
	var other := Dens.new()
	other.clock = _clock
	other.from_save(data)
	_check("pages and treasure are saved", other.pages().size() == 5 and other.to_save() == _dens.to_save())
	other.free()


func _enter(id: StringName) -> void:
	await _dens.leave()
	for place in _dens.config.places:
		if place.id == id:
			await _dens.enter(place)
	await _wait(3)


## Nobody disturbs the rest of the test.
func _quiet() -> void:
	for guard in _dens.den.guards:
		guard.set_physics_process(false)


func _kill(guard: DenMonster) -> void:
	var hit := Hit.new()
	hit.damage = 99999.0
	guard.take_hit(hit)


func _all_xp() -> int:
	var sum := _player.progress.xp
	for i in _player.progress.level - 1:
		sum += _player.progress.config.xp_for_next[i]
	return sum


func _next_morning() -> void:
	_go_to(12.0)
	_go_to(6.5)


func _go_to(hour: float) -> void:
	_clock.advance(fposmod(hour - _clock.hour, 24.0))


func _stand(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO


func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


func _gap(a: Vector3, b: Vector3) -> float:
	return _flat(a).distance_to(_flat(b))


func _until(condition: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if condition.call():
			return true
		await physics_frame
	return condition.call()


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _check(label: String, passed: bool) -> void:
	print("%s  %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1
