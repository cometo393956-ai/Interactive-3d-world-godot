extends SceneTree
## Headless check of the sounds: every monster has its own voice, every gun its
## own shot, and the music follows the day, the night, caves and bosses.
## Run: godot --headless --fixed-fps 60 --script res://tests/sound_test.gd

const CRIES: Array[String] = ["idle", "notice", "attack", "hurt", "die"]

var _main: Node
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.use_folder("user://test_sound_%d/" % OS.get_process_id())
	Sounds.is_mute = false # The players are part of this test.
	_check_files()
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	current_scene = _main
	var player: Player = _main.get_node("Player")
	player.input.queue_free()
	var input := PlayerInput.new()
	player.add_child(input)
	player.input = input
	while not (_main.get_node("VillaMonsters") as VillaMonsters).is_ready:
		await physics_frame
	await _check_music()
	await _check_moments(player)
	Game.forget_folder()
	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _check_files() -> void:
	var used: Dictionary[String, String] = {}
	var missing: Array[String] = []
	var kinds := 0
	for file in ResourceLoader.list_directory("res://data/monsters"):
		var config: MonsterConfig = load("res://data/monsters/" + file)
		for cry in CRIES:
			var sound := "voices/%s_%s" % [config.voice_name(), cry]
			if not Sounds.has(sound):
				missing.append(sound)
		if config.voice == &"":
			kinds += 1
			used[Sounds.pick("voices/%s_die" % config.id).resource_path] = file
	_check(missing.is_empty(), "every monster has all its cries %s" % [missing])
	_check(kinds == 12 and used.size() == kinds, "no two kinds of monster sound the same (%d voices)" % used.size())
	for file in ResourceLoader.list_directory("res://data/guns"):
		var gun: GunConfig = load("res://data/guns/" + file)
		_check(Sounds.has("guns/" + gun.id), "the %s has its own shot" % gun.display_name)
	for file in ResourceLoader.list_directory("res://data/animals"):
		var animal: AnimalConfig = load("res://data/animals/" + file)
		_check(Sounds.has(animal.cry), "the %s has a cry" % animal.title)
	# Every name used in a script must have its file.
	var pattern := RegEx.create_from_string("Sounds\\.play(?:_at)?\\(\"([a-z_/]+)\"(?: if [^\"]+ else \"([a-z_/]+)\")?")
	var wrong: Array[String] = []
	var count := 0
	for path in _scripts("res://scripts"):
		for found in pattern.search_all(FileAccess.get_file_as_string(path)):
			for sound in [found.get_string(1), found.get_string(2)]:
				if sound != "" and not sound.ends_with("/"):
					count += 1
					if not Sounds.has(sound):
						wrong.append(sound)
	_check(count > 35 and wrong.is_empty(), "all %d sounds named in the scripts exist %s" % [count, wrong])


func _scripts(folder: String) -> Array[String]:
	var all: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			all.append(folder + "/" + file)
	for inner in DirAccess.get_directories_at(folder):
		all.append_array(_scripts(folder + "/" + inner))
	return all


func _check_music() -> void:
	var clock: GameClock = _main.get_node("Clock")
	var mood: Mood = _main.get_node("Mood")
	var music: MusicBox = _main.get_node("Mood/Music")
	var air: MusicBox = _main.get_node("Mood/Air")
	await _wait(10)
	_check(music.piece == "day" and air.piece == "wind", "quiet music and wind by day")
	clock.day = 1
	clock.skip_to_next_phase()
	clock.skip_to_next_phase()
	await _wait(10)
	_check(clock.is_night() and music.piece == "night", "tense music at night")
	mood.watch.pack.boss_came.emit(mood.watch.pack.living()[0])
	await _wait(10)
	_check(music.piece == "boss", "a boss has his own music")
	mood.watch.pack.living()[0].health.lose(1e6)
	await _wait(10)
	_check(music.piece == "night", "it ends with him")
	await _wait(240)
	var loud := music.get_children().filter(func(player: AudioStreamPlayer) -> bool: return player.playing)
	_check(loud.size() == 1, "only one piece plays after the change")
	var dens: Dens = _main.get_node("Dens")
	clock.skip_to_next_phase()
	dens.enter(dens.config.places[0])
	await _wait(120)
	_check(dens.den != null and music.piece == "cave" and air.piece == "cave", "caves have their own music and air")
	_check(AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index(&"Sound"), 0), "a cave echoes")
	dens.leave()
	await _wait(120)
	_check(music.piece == "day" and not AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index(&"Sound"), 0), "outside it is as before")


func _check_moments(player: Player) -> void:
	for moment: Array in [["ui/level", func() -> void: player.progress.add_level()],
			["ui/coins", func() -> void: player.progress.add_coins(5)],
			["ui/item", func() -> void: player.bag.add(&"fruit")],
			["player/hurt", func() -> void: player.take_hit(Hit.new())]]:
		Sounds._played.erase(moment[0])
		moment[1].call()
		await _wait(2)
		_check(Sounds._played.has(moment[0]), "%s is heard" % moment[0])


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _check(passed: bool, text: String) -> void:
	print(("PASS " if passed else "FAIL ") + text)
	if not passed:
		_failures += 1
