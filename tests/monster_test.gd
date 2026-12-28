extends SceneTree
## Headless check of Milestone 3: the ghouls by day and night, and the gate.
## Run: godot --headless --fixed-fps 60 --script res://tests/monster_test.gd
## Add "-- day" or "-- night" to run one half.

# Seconds for the 300 m from the villa to the house.
const WALK_TIME := 270.0
const FAR := Vector3(30, 1, -60)

var _clock: GameClock
var _player: Player
var _input: PlayerInput
var _villa: Villa
var _gate: VillaGate
var _house: House
var _pack: VillaMonsters
# These tests are about ghouls.
var _nights: VillaConfig = preload("res://tests/ghoul_nights.gd").use()
var _failures := 0
var _blows := 0
var _knocks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(7)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_clock = main.get_node("Clock")
	_player = main.get_node("Player")
	_villa = main.get_node("Villa")
	_gate = _villa.get_node("Gate")
	_house = main.get_node("House")
	_pack = main.get_node("VillaMonsters")
	_input = PlayerInput.new()
	_player.add_child(_input)
	_player.input = _input
	_player.bag.crystals = 100000
	_player.was_hit.connect(func(_hit: Hit) -> void: _blows += 1)
	_house.struck.connect(func(_damage: float, _at: Vector3) -> void: _knocks += 1)
	# Nobody and nothing may die of the blows counted here.
	_player.health.setup(1000000.0)
	_house.health.setup(1000000.0)
	_house.door.setup(1000000.0)
	await main.get_node("NavGround").walkable
	await _wait(5)

	var part := OS.get_cmdline_user_args()
	if part.is_empty() or part[0] == "day":
		await _test_dodge()
		await _test_day_wander()
		await _test_day_alarm()
		await _test_gate_leash()
		await _test_day_kill()
	if part.is_empty() or part[0] == "night":
		await _test_night_march()
		await _test_night_hunt()
		await _test_dawn()
	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _test_dodge() -> void:
	await _put(Vector3(10, 0.1, 10))
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q
	key.pressed = true
	_player.input = _player.get_node("Input")
	var start := _player.global_position
	Input.parse_input_event(key)
	await _wait(40)
	var hop := start.distance_to(_player.global_position)
	_check("Q dodges backwards (%.1f m)" % hop, hop > 2.0 and hop < 4.5)
	_player.input = _input


func _test_day_wander() -> void:
	_check("six ghouls live in the villa", _pack.living().size() == 6)
	_check("they start inside, away from each other", _all_inside() and _widest_gap() > 10.0)
	await _put(_in_villa(0, 6))
	var start := _pack.living().map(func(m: Monster) -> Vector3: return m.global_position)
	var calm := true
	for i in 60 * 25:
		await physics_frame
		calm = calm and _all_in([Monster.State.WANDER]) and _all_inside()
	var moved := 0
	for i in start.size():
		if start[i].distance_to(_pack.living()[i].global_position) > 1.0:
			moved += 1
	_check("by day they wander inside and ignore Alex beside them", calm and _blows == 0)
	_check("they do walk about (%d of 6)" % moved, moved >= 4)


func _test_day_alarm() -> void:
	# Place them by hand: two within 25 m of the shot, one beyond.
	var ghouls := _pack.living()
	_place(ghouls[0], _in_villa(-18, 18))
	_place(ghouls[1], _in_villa(-10, 5))
	_place(ghouls[2], _in_villa(18, 18))
	for i in range(3, 6):
		_place(ghouls[i], _in_villa(19, 12 - i))
	await _put(_in_villa(-12, 18))
	await _wait(3)
	_check("an unaware ghoul is open to a stealth shot", ghouls[0].health.unaware)
	var before := ghouls[0].health.current
	await _shoot(ghouls[0])
	var lost := before - ghouls[0].health.current
	_check("the stealth bonus counts (%.0f damage)" % lost, lost >= _player.gun.config.damage * 1.5)
	_check("the shot one is alerted", ghouls[0].state == Monster.State.ALERT)
	_check("one within 25 m is alerted too", ghouls[1].state == Monster.State.ALERT)
	_check("those beyond 25 m are not", range(2, 6).all(func(i: int) -> bool: return ghouls[i].state == Monster.State.WANDER))
	_check("no stealth bonus once alerted", not ghouls[0].health.unaware)
	var hit := await _until(func() -> bool: return _blows > 0, 10.0)
	_check("they chase Alex and hit him", hit)


func _test_gate_leash() -> void:
	# Lead them to the gate, then step outside.
	await _put(_in_villa(0, 19))
	await _until(func() -> bool: return _gate.openness > 0.9, 3.0)
	_check("by day the gate opens for Alex", _gate.openness > 0.9)
	await _until(func() -> bool: return _hunters().any(func(m: Monster) -> bool: \
			return m.global_position.distance_to(_player.global_position) < 4.0), 10.0)
	_check("still hunted at the gate", not _hunters().is_empty())
	await _put(_in_villa(0, 26))
	_blows = 0
	var kept_in := true
	for i in 60 * 5:
		await physics_frame
		kept_in = kept_in and _all_inside()
	_check("outside the gate they give up", _hunters().is_empty())
	_check("none followed or struck him out there", kept_in and _blows == 0)
	_check("they walk back", _pack.living().any(func(m: Monster) -> bool: return m.is_going_home()))
	await _put(FAR)
	await _until(func() -> bool: return _all_in([Monster.State.WANDER]), 40.0)
	_check("and wander again", _all_in([Monster.State.WANDER]))
	await _wait(120)
	_check("the gate shuts behind him (%.1f)" % _gate.openness, _gate.openness == 0.0 and not _gate.get_node("Solid/Shape").disabled)


func _test_day_kill() -> void:
	await _put(FAR)
	var marcher: Monster = _pack.living().filter(func(m: Monster) -> bool: return m.marches)[0]
	var body: WeakRef = weakref(marcher)
	_kill(marcher)
	await _wait(5)
	_check("a dead ghoul falls", marcher.state == Monster.State.DEAD and _pack.living().size() == 5)
	await _until(func() -> bool: return _all_in([Monster.State.WANDER]), 20.0)
	_go_to(20.0)
	await _wait(120)
	_check("the one killed by day misses the attack", _marchers().size() == 2)
	_check("its body is gone after a while", await _until(func() -> bool: return body.get_ref() == null, 10.0))


func _test_night_march() -> void:
	await _put(Vector3(0, 0.5, 0)) # In the living room.
	_go_to(8.0)
	await _until(func() -> bool: return _all_in([Monster.State.WANDER]), 100.0)
	_check("a morning refills the villa, with more for night 2", _pack.living().size() == 8)
	_go_to(18.5)
	await _wait(60)
	_check("in the evening they still wander", _all_in([Monster.State.WANDER]))
	_go_to(20.0)
	await _wait(90)
	_check("at night the gate stands open", _gate.openness == 1.0)
	var expected := _pack.living().filter(func(m: Monster) -> bool: return m.marches).size()
	_check("the first group of tonight's %d marches" % expected, expected == 5 and _marchers().size() == _pack.config.group_size)
	_check("the others stay to guard", _pack.living().size() > expected)
	var arrived := await _until(func() -> bool: return _attackers().size() == expected, WALK_TIME)
	_check("they reach the house and beat on its walls (%d)" % _attackers().size(), arrived)
	_knocks = 0
	_blows = 0
	await _wait(240)
	_check("every one lands blows on it (%d in 4 s)" % _knocks, _knocks >= expected * 2)
	_check("Alex is safe inside", _blows == 0)
	_check("they stay out of the rooms", _attackers().all(func(m: Monster) -> bool: return not _house.is_inside(m.global_position)))


func _test_night_hunt() -> void:
	# Out of the back of the house, in view.
	await _put(Vector3(0, 0.1, 14))
	var seen := await _until(func() -> bool: return not _hunters().is_empty(), 5.0)
	_check("outside at night they attack on sight", seen)
	_check("and hit him", await _until(func() -> bool: return _blows > 0, 12.0))
	await _put(Vector3(0, 3.5, 6)) # Balcony.
	_check("on the balcony he is safe, they return to the walls",
			await _until(func() -> bool: return _hunters().is_empty() and not _attackers().is_empty(), 30.0))

	var guard: Monster = _pack.living().filter(func(m: Monster) -> bool: return not m.marches)[0]
	_place(guard, _in_villa(0, 16))
	guard._enter(Monster.State.WANDER)
	await _put(_in_villa(0, 50))
	_input.crouch = true
	await _wait(60)
	_check("34 m away he is not noticed", guard.state == Monster.State.WANDER)
	await _put(_in_villa(0, 36))
	_place(guard, _in_villa(0, 14))
	await _wait(60)
	_check("crouching at 22 m he is not noticed", guard.state == Monster.State.WANDER)
	_input.crouch = false
	seen = await _until(func() -> bool: return guard.state == Monster.State.CHASE, 4.0)
	_check("standing up he is", seen)
	var left := await _until(func() -> bool: return not _villa.contains(guard.global_position), 10.0)
	_check("at night the gate does not stop them", left)
	await _put(Vector3(90, 5, -90))
	_check("far away it loses him and goes home",
			await _until(func() -> bool: return guard.state == Monster.State.RETURN, 8.0))


func _test_dawn() -> void:
	var before := _pack.living().size()
	_kill(_marchers()[0] if not _marchers().is_empty() else _attackers()[0])
	await _wait(5)
	_check("one is dead before dawn", _pack.living().size() < before)
	_go_to(6.5)
	await _wait(5)
	_check("at dawn the villa is full again, with more for night 3", _pack.living().size() == 10)
	# A chase takes a few seconds to give up.
	_check("the attackers turn back", await _until(func() -> bool: return _pack.living().all(func(m: Monster) -> bool: \
			return _villa.contains(m.global_position) or m.is_going_home()), 6.0))
	var home := await _until(func() -> bool: return _all_inside() and _all_in([Monster.State.WANDER]), WALK_TIME)
	_check("they walk home through the gate and wander", home)


func _go_to(hour: float) -> void:
	_clock.advance(fposmod(hour - _clock.hour, 24.0))


func _in_villa(x: float, z: float) -> Vector3:
	return _villa.to_global(Vector3(x, 0.1, z))


func _put(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	await _wait(2)


func _place(ghoul: Monster, at: Vector3) -> void:
	ghoul.global_position = at
	ghoul.velocity = Vector3.ZERO
	ghoul._goal = at


## Aims at the chest and fires one real shot.
func _shoot(ghoul: Monster) -> void:
	_input.aim = true
	await _wait(20)
	var rig: CameraRig = _player.get_node("CameraRig")
	var gap := (ghoul.get_node("Body/BodyHurtbox") as Node3D).global_position - _player.eye_position()
	rig.yaw = atan2(-gap.x, -gap.z)
	rig.pitch = asin(gap.normalized().y)
	_input.fire = true
	await _wait(2)
	_input.fire = false
	_input.aim = false
	await _wait(2)


func _kill(ghoul: Monster) -> void:
	var hit := Hit.new()
	hit.damage = 9999.0
	ghoul.health.apply_hit(hit)


func _all_in(states: Array) -> bool:
	return _pack.living().all(func(m: Monster) -> bool: return m.state in states)


func _all_inside() -> bool:
	return _pack.living().all(func(m: Monster) -> bool: return _villa.contains(m.global_position))


func _widest_gap() -> float:
	var widest := 0.0
	for a in _pack.living():
		for b in _pack.living():
			widest = maxf(widest, a.global_position.distance_to(b.global_position))
	return widest


func _hunters() -> Array:
	return _pack.living().filter(func(m: Monster) -> bool: return m.state in [Monster.State.ALERT, Monster.State.CHASE] \
			or (m.state == Monster.State.ATTACK and not m.is_attacking_house()))


func _marchers() -> Array:
	return _pack.living().filter(func(m: Monster) -> bool: return m.state == Monster.State.MARCH)


func _attackers() -> Array:
	return _pack.living().filter(func(m: Monster) -> bool: return m.is_attacking_house())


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
