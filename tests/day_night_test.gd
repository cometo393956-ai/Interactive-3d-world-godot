extends SceneTree
## Headless check of Milestone 4: clock, skip key, sky, fog and snowfall.
## Run: godot --headless --fixed-fps 60 --script res://tests/day_night_test.gd

var _clock: GameClock
var _phases: Array[int] = []
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Settings.test_keys = true # Off in normal play; this test presses them.
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_clock = main.get_node("Clock")
	_clock.phase_changed.connect(func(phase: int) -> void: _phases.append(phase))
	var sun: DirectionalLight3D = main.get_node("DayNight/Sun")
	var moon: DirectionalLight3D = main.get_node("DayNight/Moon")
	var air: Environment = main.get_node("Environment").environment
	var snowfall: Snowfall = main.get_node("Snowfall")
	await _wait(5)
	_check("starts in the morning of day 1", _clock.day == 1 and _clock.phase == GameClock.Phase.DAY)

	var before := _clock.hour
	await _wait(600)
	# 24 hours in 30 minutes is 0.8 game minutes per second.
	var minutes := (_clock.hour - before) * 60.0
	_check("10 real seconds are 8 game minutes (%.2f)" % minutes, absf(minutes - 8.0) < 0.05)
	_check("phases last 15, 2.5 and 12.5 minutes", _real_minutes(6, 18) == 15.0 \
			and _real_minutes(18, 20) == 2.5 and _real_minutes(20, 30) == 12.5)

	_go_to(12.0)
	await _wait(30)
	var day_fog := air.volumetric_fog_density
	var day_snow := snowfall.amount_ratio
	_check("noon: sun up, moon hidden", sun.visible and not moon.visible and sun.global_basis.z.y > 0.5)
	_check("snow falls by day", snowfall.emitting and day_snow > 0.2)

	await _press_skip()
	_check("T goes to evening", _clock.phase == GameClock.Phase.EVENING and is_equal_approx(snappedf(_clock.hour, 0.1), 18.0))
	await _wait(30)
	_check("the sun is low in the evening", sun.visible and sun.global_basis.z.y < 0.4)
	await _press_skip()
	_check("T goes to night", _clock.is_night() and is_equal_approx(snappedf(_clock.hour, 0.1), 20.0))
	_go_to(23.0)
	await _wait(30)
	_check("night: moon up, sun hidden", moon.visible and not sun.visible and moon.light_energy < 0.6)
	_check("night has thicker fog and snow", air.volumetric_fog_density > day_fog * 2.0 and snowfall.amount_ratio > day_snow)
	await _press_skip()
	_check("T goes to the next morning", _clock.day == 2 and _clock.phase == GameClock.Phase.DAY)
	_check("each phase is announced once", _phases == [1, 2, 0])

	_go_to(5.99)
	_phases.clear()
	await _wait(120)
	_check("06:00 comes by itself and starts day 3", _clock.day == 3 and _phases == [0])

	_go_to(12.0)
	_phases.clear()
	_go_to(9.0)
	_check("a long jump announces every phase", _phases == [1, 2, 0] and _clock.day == 4)

	var gaps := 0
	for i in 24 * 12:
		_go_to(i / 12.0)
		await process_frame
		if sun.visible and moon.visible:
			gaps += 1
	_check("sun and moon never shine together", gaps == 0)

	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _real_minutes(from: float, to: float) -> float:
	return (to - from) / 24.0 * _clock.config.real_minutes_per_day


func _go_to(hour: float) -> void:
	_clock.advance(fposmod(hour - _clock.hour, 24.0))


func _press_skip() -> void:
	for pressed: bool in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_T
		key.pressed = pressed
		Input.parse_input_event(key)
		await _wait(2)


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _check(label: String, passed: bool) -> void:
	print("%s  %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1
