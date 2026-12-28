extends SceneTree
## Headless check of Milestone 5: health, the front door, monsters indoors,
## the balcony, sleeping, bigger nights, winning, losing and trying again.
## Run: godot --headless --fixed-fps 60 --script res://tests/siege_test.gd
## Add "-- house", "-- balcony", "-- nights" or "-- lose" to run one part.

const LIVING_ROOM := Vector3(-1.5, 0.5, 0.5)
const UPSTAIRS := Vector3(-2, 3.5, 1)
const BALCONY := Vector3(0, 3.5, 6.4)
const FAR := Vector3(30, 1, -60)

var _main: Node
var _clock: GameClock
var _player: Player
var _input: PlayerInput
var _house: House
var _pack: VillaMonsters
var _watch: NightWatch
var _end: EndScreen
# These tests are about ghouls.
var _nights: VillaConfig = preload("res://tests/ghoul_nights.gd").use()
var _failures := 0
var _news: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Settings.test_keys = true # Off in normal play; this test presses them.
	Game.use_folder("user://test_siege_%d/" % OS.get_process_id())
	var parts := {
		"house": [_test_health, _test_door, _test_attack_key, _test_break_in, _test_sleep, _test_shut_in],
		"balcony": [_test_balcony],
		"nights": [_test_nights, _test_win, _test_restart],
		"lose": [_test_groups, _test_lose_alex, _test_lose_house],
	}
	var chosen := OS.get_cmdline_user_args()
	for part: String in parts:
		if not chosen.is_empty() and part not in chosen:
			continue
		seed(5)
		paused = false
		change_scene_to_file("res://scenes/main.tscn")
		await _meet_world()
		for test: Callable in parts[part]:
			await test.call()
	Game.forget_folder()
	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


## Finds everything again after the scene was loaded.
func _meet_world(has_plenty := true) -> void:
	await scene_changed
	while not current_scene is World:
		await scene_changed
	_main = current_scene
	_clock = _main.get_node("Clock")
	_player = _main.get_node("Player")
	_house = _main.get_node("House")
	_pack = _main.get_node("VillaMonsters")
	_watch = _main.get_node("NightWatch")
	_end = _main.get_node("EndScreen")
	_input = PlayerInput.new()
	_player.add_child(_input)
	_player.input = _input
	if has_plenty:
		_player.bag.crystals = 100000
	_news.clear()
	_watch.announced.connect(func(text: String) -> void: _news.append(text))
	# This takes real time, however fast the test runs.
	while not _pack.is_ready:
		await physics_frame
	await _wait(5)


func _test_health() -> void:
	var config := _player.config
	_check("Alex and the house start with full health", _player.health.current == config.max_health \
			and _house.health.current == _house.config.max_health)
	_hurt_alex(40.0)
	_check("a blow costs him health", is_equal_approx(_player.health.current, config.max_health - 40.0))
	await _wait(int(config.recovery_delay * 60.0) - 10)
	_check("he does not recover at once", is_equal_approx(_player.health.current, config.max_health - 40.0))
	await _wait(5 * 60)
	var back := _player.health.current - (config.max_health - 40.0)
	_check("then slowly (%.0f in 5 s)" % back, back > 5.0 and back < 12.0)
	_player.health.heal(1000.0)
	_check("never above the maximum", _player.health.current == config.max_health)


func _test_door() -> void:
	var door := _house.door
	await _put(Vector3(0, 0.5, 2.6))
	_check("the door is offered from inside", _player.interactor.target != null and not door.is_passable())
	await _press(KEY_E)
	await _wait(40)
	_check("the E key opens it", door.is_passable() and door.openness == 1.0)
	await _put(Vector3(0, 0.5, 3.9))
	_input.queue_interact()
	await _wait(60)
	_check("it does not shut on somebody", door.is_passable())
	await _put(LIVING_ROOM)
	await _wait(40)
	_check("it shuts when he steps away", not door.is_passable() and door.openness == 0.0)
	await _put(Vector3(-3.4, 3.5, 1.3))
	var bed := _player.interactor.target
	_check("the bed cannot be used by day", bed == _house.bed and not bed.is_usable)
	_input.queue_interact()
	await _wait(5)
	_check("pressing E there does nothing", _clock.day == 1 and _clock.phase == GameClock.Phase.DAY)


func _test_attack_key() -> void:
	await _put(UPSTAIRS)
	await _press(KEY_N)
	_check("N starts night 1", _clock.is_night() and _clock.day == 1 and _news.back().begins_with("Night 1"))
	var tonight := _pack.attackers()
	var farthest := 0.0
	for monster in tonight:
		farthest = maxf(farthest, monster.global_position.distance_to(_house.global_position))
	_check("3 attackers are already close (%.0f m)" % farthest, tonight.size() == 3 and farthest < 45.0)
	var start := _clock.hour
	var arrived := await _until(func() -> bool: return _beaters().size() == 3, 40.0)
	_check("they reach the house (%.0f s)" % ((_clock.hour - start) * 75.0), arrived)


func _test_break_in() -> void:
	var door := _house.door
	var full := _player.health.max_health
	_player.health.setup(100000.0)
	_check("while the door holds nobody is inside", _intruders() == 0)
	var before := _house.health.current
	var broke := await _until(func() -> bool: return door.is_broken, 60.0)
	_check("monsters break the front door", broke)
	_check("the house is damaged too (%.0f)" % (before - _house.health.current), _house.health.current < before)
	_check("the news says so", _news.has("The front door is broken!"))
	_check("they come in", await _until(func() -> bool: return _intruders() > 0, 15.0))
	var hurt := await _until(func() -> bool: return _player.health.current < 100000.0, 20.0)
	_check("and hurt Alex upstairs", hurt)
	await _put(Vector3(3.6, 0.5, 0.5))
	_player.health.setup(100000.0)
	_check("and in the kitchen", await _until(func() -> bool: return _player.health.current < 100000.0, 20.0))
	await _put(BALCONY)
	_player.health.setup(100000.0)
	_check("and on the balcony", await _until(func() -> bool: return _player.health.current < 100000.0, 20.0))
	_player.health.setup(full)


func _test_sleep() -> void:
	_player.health.setup(100000.0)
	await _put(Vector3(-3.4, 3.5, 1.3))
	await _wait(5)
	_check("no sleep while attackers live", not _house.bed.is_usable)
	_input.queue_interact()
	await _wait(5)
	_check("the bed refuses", _clock.is_night())
	for monster in _pack.attackers():
		_kill(monster)
	await _wait(10)
	_check("the attack is over once they are dead", _watch.is_cleared and _news.back().begins_with("The attack is over"))
	await _put(Vector3(-3.4, 3.5, 1.3))
	_player.health.setup(_player.config.max_health)
	_hurt_alex(50.0)
	var worn := _house.health.current
	_input.queue_interact()
	await _wait(3)
	_check("he sleeps until 06:00", _clock.day == 2 and is_equal_approx(snappedf(_clock.hour, 0.05), 6.0))
	_check("and wakes up healthy", _player.health.current == _player.health.max_health)
	_check("the door is mended, the house partly repaired", not _house.door.is_broken \
			and _house.door.health.current == _house.config.door_health and _house.health.current > worn)
	await _wait(60)
	_check("the mended door is shut", not _house.door.is_passable())


func _test_shut_in() -> void:
	# A monster that Alex locks in breaks out; one going home is let out.
	_player.health.setup(100000.0)
	await _put(Vector3(0, 0.1, 25))
	await _press(KEY_N)
	var caught := _pack.attackers()[0]
	for monster in _pack.attackers():
		if monster != caught:
			_kill(monster)
	await _put(FAR)
	caught.rush_from(LIVING_ROOM)
	_check("one shut in breaks the door from inside", # 49 blows, about 59 seconds.
			await _until(func() -> bool: return _house.door.is_broken, 75.0))
	_house.door.mend()
	caught.rush_from(LIVING_ROOM)
	await _wait(60)
	_clock.sleep_until_morning()
	_check("at dawn the door lets it out",
			await _until(func() -> bool: return not _house.is_inside(caught.global_position), 15.0))
	_check("without breaking", not _house.door.is_broken)
	_check("and shuts again", await _until(func() -> bool: return not _house.door.is_passable(), 8.0))


func _test_balcony() -> void:
	# Fought for real, with the rifle, from the balcony. Night 3.
	_clock.advance(48.0)
	await _put(BALCONY)
	await _press(KEY_N)
	_check("night 3 brings 7", _pack.attackers().size() == 7 and _clock.day == 3)
	var shots := [0]
	_player.gun.fired.connect(func(_e: Vector3, _n: Vector3, _h: bool) -> void: shots[0] += 1)
	var won := await _until(_shoot_the_next, 120.0)
	_input.fire = false
	_input.aim = false
	await _wait(5)
	_check("a sharpshooter on the balcony ends the attack (%d shots, Alex %.0f, house %.0f, door %.0f)" % [
			shots[0], _player.health.current, _house.health.current, _house.door.health.current],
			won and not _watch.is_over and _watch.is_cleared)
	# Close to the wall, seen through the open railing.
	var rig: CameraRig = _player.get_node("CameraRig")
	for x: float in [2.5, -2.5]:
		await _put(Vector3(x, 3.5, 6.0))
		var spot := Vector3(signf(x) * 4.7, 1.62, 4.7)
		var ray := PhysicsRayQueryParameters3D.create(_player.eye_position(), spot, Gun.SHOT_MASK)
		var clear := root.world_3d.direct_space_state.intersect_ray(ray).is_empty()
		var gap := (spot - _player.eye_position()).normalized()
		_check("the front corner at x %.1f can be hit from the balcony" % spot.x, clear and asin(gap.y) > deg_to_rad(_player.config.min_pitch))
	rig.pitch = 0.0


func _test_nights() -> void:
	_player.health.setup(1000000.0)
	await _put(FAR)
	var sizes: Array[int] = []
	var strength := _pack.living()[0].strength
	for night in 7:
		for monster in _pack.attackers() if night > 0 else []:
			_kill(monster)
		await _wait(10)
		_house.health.setup(1000000.0)
		await _press(KEY_N)
		sizes.append(_pack.attackers().size())
	_check("every night is bigger %s" % [sizes], sizes == preload("res://tests/ghoul_nights.gd").COUNTS)
	_check("at most 25 monsters at once (%d)" % _pack.living().size(), _pack.living().size() <= 25)
	_check("later ones hit harder", _pack.living()[0].strength > strength)
	_house.door.setup(1000000.0)
	var all_there := await _until(func() -> bool: return _beaters().size() >= 18, 90.0)
	_check("all 18 of night 7 get at the house (%d)" % _beaters().size(), all_there)
	# Again, but this time the door is already down when they come.
	await _put(UPSTAIRS)
	_house.door.strike(1e9)
	_pack.rush_house(Vector2(30, 60))
	# Some hear him through the door, the others beat on the walls.
	var idle := func() -> int:
		return _pack.attackers().filter(func(m: Monster) -> bool:
			return not m.is_attacking_house() and not _house.is_inside(m.global_position)).size()
	await _until(func() -> bool: return _intruders() >= 6 and idle.call() == 0, 60.0)
	_check("a crowd gets through the door and up the stairs (%d inside)" % _intruders(), _intruders() >= 6)
	_check("and the others attack the walls (%d do nothing)" % idle.call(), idle.call() == 0)


func _test_win() -> void:
	for monster in _pack.attackers():
		_kill(monster)
	await _until(func() -> bool: return _watch.is_cleared, 10.0)
	await _put(Vector3(-3.4, 3.5, 1.3))
	_check("night 7 is not won before morning", _clock.day == 7 and not _watch.is_over)
	_input.queue_interact()
	await _wait(3)
	_check("the morning after night 7 wins", _watch.is_over)
	# On to Miss Lucy's study, where he gets his grade.
	await _until(func() -> bool: return current_scene is Study, 8.0)
	_check("then comes the ending", current_scene is Study)
	var grade := Game.result
	_check("with a grade out of 100: %s" % grade, grade.total == mini(grade.accuracy + grade.house + grade.life, 100) \
			and grade.words != "" and grade.accuracy <= 60 and grade.house <= 20 and grade.life == 20)
	_check("and Free Roam is unlocked", Game.profile.passed)
	await _until(func() -> bool: return current_scene is MainMenu, 90.0)
	_check("after it the game is back at the menu", current_scene is MainMenu and not paused)


## A new exam from the menu, one day played, a death, and that day again.
func _test_restart() -> void:
	var menu: MainMenu = current_scene
	var free := menu.lines().filter(func(line: CrystalButton) -> bool: return line.words == "Free Roam")
	_check("the menu offers Free Roam now", free.size() == 1 and not free[0].disabled)
	Game.start_new(Game.Mode.STORY)
	await _meet_world()
	_check("a new exam begins on day 1", not paused and _clock.day == 1 and _clock.phase == GameClock.Phase.DAY \
			and not _end.visible and _pack.living().size() == 6 and _watch.exam.kills == 0)
	_check("with everything whole", _player.health.current == _player.config.max_health \
			and _house.health.current == _house.config.max_health and not _house.door.is_broken)
	_player.bag.crystals = 77
	_player.progress.add_level()
	_player.progress.coins = 260
	_clock.advance(24.0)
	await _wait(5)
	_player.progress.coins = 9
	_player.bag.crystals = 1
	_hurt_alex(1e9)
	await _until(func() -> bool: return _end.visible, 5.0)
	await _press(KEY_ESCAPE)
	_check("Esc does not carry on behind the lose screen", paused and not _main.get_node("PauseMenu").visible)
	_check("it offers to try again or exit", _end.get_node("Center/Box/Restart").text == "Try again" \
			and _end.get_node("Center/Box/Quit").text == "Exit")
	_end.get_node("Center/Box/Restart").pressed.emit()
	await _meet_world(false)
	_check("Try again goes back to that morning", not paused and _clock.day == 2 and _clock.phase == GameClock.Phase.DAY \
			and not _end.visible and not _player.is_dead() and _player.progress.level == 2)
	_check("with what he had then", _player.progress.coins == 260 and _player.bag.crystals == 77)
	_check("but Miss Lucy knows he died", _watch.exam.deaths == 1)


## Without the test key they come in groups, all the way from the villa.
func _test_groups() -> void:
	_clock.advance(24.0 + 20.0 - _clock.hour)
	var marching := func() -> int: return _pack.living().filter(func(m: Monster) -> bool: return m.state == Monster.State.MARCH).size()
	await _put(FAR)
	await _wait(30)
	_check("the first group sets out", _pack.attackers().size() == 5 and marching.call() == 3)
	await _wait(int(_pack.config.group_gap.x * 60.0))
	_check("the next one follows", marching.call() == 5)


func _test_lose_alex() -> void:
	await _put(Vector3(0, 0.1, 30))
	_pack.rush_house(Vector2(30, 40))
	var died := await _until(func() -> bool: return _player.is_dead(), 60.0)
	_check("ghouls can kill Alex", died)
	_input.move = Vector2(0, 1)
	var at := _player.global_position
	await _wait(60)
	_check("a dead Alex stays down", at.distance_to(_player.global_position) < 1.5)
	await _until(func() -> bool: return _end.visible, 5.0)
	_check("lose screen: %s" % _end.get_node("Center/Box/Reason").text, _end.visible and paused \
			and _end.get_node("Center/Box/Title").text == "You lost" and _end.get_node("Center/Box/Reason").text.contains("Alex"))
	_end.get_node("Center/Box/Restart").pressed.emit()
	await _meet_world()


func _test_lose_house() -> void:
	await _put(FAR)
	await _press(KEY_N)
	_house.health.current = 60.0
	_check("the house can be destroyed", await _until(func() -> bool: return _house.health.is_dead(), 90.0))
	await _until(func() -> bool: return _end.visible, 5.0)
	_check("lose screen: %s" % _end.get_node("Center/Box/Reason").text, _end.visible \
			and _end.get_node("Center/Box/Reason").text.contains("house"))


## One tick of a player who aims well but reacts slowly. True when done.
func _shoot_the_next() -> bool:
	if _watch.is_cleared or _watch.is_over:
		return true
	_input.aim = true
	_input.fire = false
	var eye := _player.eye_position()
	var best: Node3D = null
	var closest := 45.0
	for monster in _pack.living():
		var chest: Node3D = monster.get_node("Body/BodyHurtbox")
		var ray := PhysicsRayQueryParameters3D.create(eye, chest.global_position, Gun.SHOT_MASK)
		ray.collide_with_areas = true
		var seen: Object = root.world_3d.direct_space_state.intersect_ray(ray).get("collider")
		var gap := chest.global_position.distance_to(eye)
		if seen is Hurtbox and seen.health == monster.health and gap < closest:
			best = chest
			closest = gap
	if best == null:
		return false
	var rig: CameraRig = _player.get_node("CameraRig")
	var way := (best.global_position - eye).normalized()
	# The view swings at a human speed.
	rig.yaw = rotate_toward(rig.yaw, atan2(-way.x, -way.z), 0.04)
	rig.pitch = move_toward(rig.pitch, asin(way.y), 0.03)
	_input.fire = (-rig.view_basis().z).angle_to(way) < 0.03
	return false


func _beaters() -> Array:
	return _pack.living().filter(func(m: Monster) -> bool: return m.is_attacking_house())


func _intruders() -> int:
	return _pack.living().filter(func(m: Monster) -> bool: return _house.is_inside(m.global_position)).size()


func _hurt_alex(damage: float) -> void:
	var hit := Hit.new()
	hit.damage = damage
	_player.take_hit(hit)


func _kill(monster: Monster) -> void:
	var hit := Hit.new()
	hit.damage = 1e9
	monster.health.apply_hit(hit)


func _press(code: Key) -> void:
	var keyboard := _player.get_node("Input") as PlayerInput
	if code == KEY_E:
		_player.input = keyboard
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.pressed = pressed
		Input.parse_input_event(key)
		await _wait(2)
	if code == KEY_E:
		_player.input = _input


func _put(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	await _wait(3)


## Waits until it is true, for at most this many game seconds.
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
