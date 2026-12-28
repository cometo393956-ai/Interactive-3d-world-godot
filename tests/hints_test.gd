extends SceneTree
## Headless check of the notes for new things, the graphics settings and the
## test keys, which are off until somebody turns them on.
## Run: godot --headless --fixed-fps 60 --script res://tests/hints_test.gd

var _main: Node
var _player: Player
var _hints: Hints
var _seen: Array[String] = []
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.use_folder("user://test_hints_%d/" % OS.get_process_id())
	Settings.hints = true
	Settings.test_keys = false
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	current_scene = _main
	_player = _main.get_node("Player")
	_hints = _main.get_node("Hints")
	_hints.shown.connect(func(title: String, _text: String, _seconds: float) -> void: _seen.append(title))
	var input := PlayerInput.new()
	_player.add_child(input)
	_player.input = input
	while not (_main.get_node("VillaMonsters") as VillaMonsters).is_ready:
		await physics_frame
	_check_notes()
	await _check_showing()
	_check_graphics()
	await _check_keys()
	Game.forget_folder()
	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _check_notes() -> void:
	var missing: Array[String] = []
	for file in ResourceLoader.list_directory("res://data/monsters"):
		var config: MonsterConfig = load("res://data/monsters/" + file)
		if not _hints.config.notes.has(config.voice_name()):
			missing.append(file)
	_check(missing.is_empty(), "there is a note for every monster %s" % [missing])
	_check(_hints.config.notes.values().all(func(note: PackedStringArray) -> bool: return note.size() == 2 and note[1].length() < 150), "every note is short")


func _check_showing() -> void:
	await _wait(1000)
	_check(_seen.size() >= 2 and _seen[0] == "Moving about", "the first notes tell how to move and shoot %s" % [_seen])
	_seen.clear()
	_hints._waiting.clear()
	_player.bag.add(&"spike_trap")
	_player.bag.add(&"spike_trap")
	await _wait(1000)
	_check(_seen.count("A trap") == 1, "a trap is explained once")
	_player.bag.add(&"spike_trap")
	await _wait(700)
	_check(_seen.count("A trap") == 1, "and never again")
	_player.global_position = (_main.get_node("Shop") as Node3D).global_position + Vector3(0, 1, 6)
	await _wait(1600)
	_check("Elira the elf" in _seen, "Elira is explained when Alex comes near")
	Settings.hints = false
	_player.bag.add(&"gem")
	await _wait(300)
	_check(not "A magic gem" in _seen and _hints._waiting.is_empty(), "no notes when they are turned off")
	Settings.hints = true


func _check_graphics() -> void:
	var air: Environment = (_main.get_node("Environment") as WorldEnvironment).environment
	var sun: DirectionalLight3D = _main.get_node("DayNight/Sun")
	var reach: Array[float] = []
	for i in Graphics.levels.size():
		Settings.graphics = i
		Settings.apply()
		reach.append(sun.directional_shadow_max_distance)
		var level := Graphics.level()
		_check(root.msaa_3d == level.msaa and air.volumetric_fog_enabled == level.thick_fog and air.ssil_enabled == level.bounce_light
				and is_equal_approx(root.scaling_3d_scale, level.scale), "graphics setting %s is used" % level.title)
	_check(reach[0] < reach[1] and reach[1] < reach[2] and reach[2] < reach[3], "shadows reach farther with every step")
	Settings.graphics = 2
	Settings.apply()


func _check_keys() -> void:
	var before := _player.progress.level
	await _press("gain_level")
	_check(_player.progress.level == before, "the test keys do nothing in normal play")
	Settings.test_keys = true
	await _press("gain_level")
	_check(_player.progress.level == before + 1, "one setting turns them on")
	Settings.test_keys = false


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await _wait(3)


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _check(passed: bool, text: String) -> void:
	print(("PASS " if passed else "FAIL ") + text)
	if not passed:
		_failures += 1
