extends SceneTree
## Headless check of Stage 2: animals, the owl, daily tasks, traps and the
## dawn report.
## Run: godot --headless --fixed-fps 60 --script res://tests/wildlife_test.gd

var _main: World
var _player: Player
var _input: PlayerInput
var _pack: VillaMonsters
var _clock: GameClock
var _wildlife: Wildlife
var _layer: TrapLayer
var _task: DailyTask
var _ground: TestGround
var _said: Array[String] = []
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(6)
	Game.use_folder("user://test_wildlife_%d/" % OS.get_process_id())
	_main = load("res://scenes/main.tscn").instantiate()
	var owl: Owl = _main.get_node("Owl")
	owl.spoke.connect(func(text: String) -> void: _said.append(text))
	root.add_child(_main)
	current_scene = _main
	_player = _main.get_node("Player")
	_pack = _main.get_node("VillaMonsters")
	_clock = _main.get_node("Clock")
	_wildlife = _main.get_node("Wildlife")
	_layer = _main.get_node("Traps")
	_task = _main.get_node("Task")
	_ground = _main.get_node("TestGround")
	_input = PlayerInput.new()
	_player.add_child(_input)
	_player.input = _input
	while not _pack.is_ready:
		await physics_frame
	await _wait(200)

	_test_numbers()
	_test_owl_speaks(owl)
	await _test_fear()
	await _test_raven()
	await _test_hunt()
	await _test_flytrap()
	await _test_placing()
	await _test_traps()
	await _test_task_kinds()
	await _test_save()
	await _test_dawn(owl)
	Game.forget_folder()
	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _test_numbers() -> void:
	var is_full := true
	var stands_well := true
	for kind in _wildlife.config.kinds:
		is_full = is_full and _wildlife.living(kind.id).size() >= kind.groups * kind.group_size.x
	for animal in _wildlife.living():
		var over := animal.global_position.y - _ground.height_at(animal.global_position.x, animal.global_position.z)
		stands_well = stands_well and over > -0.4
	_check("rabbits, does, stags and ravens live here (%d)" % _wildlife.living().size(), is_full)
	_check("none has fallen through the snow", stands_well)


func _test_owl_speaks(owl: Owl) -> void:
	_check("the owl greets Alex and gives a task", _said.size() == 2 and _said[1] == _task.task.words)
	_check("the first task is the easy one", _task.task == _task.config.tasks[0])
	owl.get_node("Talk").used.emit()
	_check("he answers when spoken to", _said.size() == 3)


func _test_fear() -> void:
	var doe := _spawn(&"doe", Vector2(60, 20))
	_stand(Vector2(60, 60))
	await _wait(60)
	_check("a doe far away is calm", doe.state != Animal.State.RUN)
	_player.is_crouching = true
	_input.crouch = true
	_stand(Vector2(60, 31))
	doe._rest()
	doe._left = 100.0
	await _wait(60)
	_check("it does not notice Alex sneaking at 11 m", doe.state == Animal.State.REST)
	_input.crouch = false
	await _wait(60)
	var ran_from := doe.global_position
	_check("it runs when he stands up", doe.state == Animal.State.RUN)
	await _wait(150)
	_check("it gets away quickly", _gap(doe.global_position, ran_from) > 12.0)
	doe._rest()
	doe._left = 100.0
	_stand(Vector2(doe.global_position.x, doe.global_position.z) + Vector2(0, -30))
	await _wait(30)
	doe._rest()
	doe._left = 100.0
	_player.gun.shot_done.emit(false)
	_check("a shot scares it", doe.state == Animal.State.RUN)
	doe.queue_free()


func _test_raven() -> void:
	_stand(Vector2(60, 60))
	var raven := _spawn(&"raven", Vector2(60, 20))
	await _wait(60)
	raven.scare(raven.global_position + Vector3(0, 0, 5))
	await _wait(150)
	var over := raven.global_position.y - _ground.height_at(raven.global_position.x, raven.global_position.z)
	_check("a raven flies off (%.1f m up)" % over, over > 4.0)
	for i in 1500:
		await physics_frame
		if raven.state == Animal.State.REST:
			break
	await _wait(120)
	over = raven.global_position.y - _ground.height_at(raven.global_position.x, raven.global_position.z)
	_check("it lands again (%.2f m)" % over, raven.state == Animal.State.REST and over < 1.0)
	raven.queue_free()


func _test_hunt() -> void:
	var stag := _spawn(&"stag", Vector2(60, 20))
	var before := _task.count
	_shoot(stag, 1000.0)
	await _wait(120)
	_check("a stag dies and lies there", stag.is_dead() and not stag.is_queued_for_deletion())
	_check("a stag is no rabbit for the task", _task.count == before)
	_player.global_position = stag.global_position + Vector3(1, 0.3, 0)
	await _wait(5)
	_input.queue_interact()
	await _wait(5)
	_check("Alex takes 3 hides and 4 raw meat", _player.bag.count(&"hide") == 3 and _player.bag.count(&"raw_meat") == 4)
	await _wait(60)
	_check("it is gone afterwards", not is_instance_valid(stag))
	for item: StringName in [&"hide", &"raw_meat", &"feather"]:
		_check("Elira buys %s" % item, _player.bag.catalog.find(item).sells_for > 0)

	var coins := _player.progress.coins
	var xp := _player.progress.xp
	for i in 2:
		_shoot(_spawn(&"rabbit", Vector2(60 + i * 3, 20)), 1000.0)
	_check("two rabbits do the task: 100 XP and 40 coins",
			_task.is_done and _player.progress.coins == coins + 40 and _player.progress.xp == xp + 100)


func _test_flytrap() -> void:
	var trap := (_main.get_node("Flytraps") as Flytraps).traps[3]
	_stand(Vector2(60, 60))
	var rabbit := _spawn(&"rabbit", Vector2(trap.global_position.x + 1.6, trap.global_position.z))
	rabbit._rest()
	rabbit._left = 100.0
	for i in 400:
		await physics_frame
		if not is_instance_valid(rabbit) or rabbit.is_dead():
			break
	_check("a flytrap eats a rabbit", not is_instance_valid(rabbit) or (rabbit.is_dead() and rabbit.was_eaten))


func _test_placing() -> void:
	_stand(Vector2(0, 16))
	_input.queue_trap()
	await _wait(5)
	_check("without traps there is nothing to place", not _layer.is_placing())
	_player.bag.add(&"spike_trap", 1)
	_player.bag.add(&"frost_rune", 1)
	_input.queue_trap()
	await _wait(5)
	_check("X shows a spike trap", _layer.is_placing() and _layer.choice.id == &"spike_trap" and _input.places)
	_input.queue_place()
	await _wait(5)
	_check("a click puts it on the snow", _layer.traps().size() == 1 and _player.bag.count(&"spike_trap") == 0)
	_check("his hands are free again", not _layer.is_placing() and not _input.places)
	_input.queue_trap()
	await _wait(3)
	_input.queue_place()
	await _wait(3)
	_check("not on top of another trap", _layer.traps().size() == 1)
	_input.queue_trap()
	await _wait(3)
	_check("X after the last kind puts them away", not _layer.is_placing())
	_check("not in the house", _layer.reason_not_to_place(Vector3(0, 0.5, 0)) != "")
	_check("not far from the house", _layer.reason_not_to_place(Vector3(70, 0, 0)) != "")
	_player.global_position = _layer.traps()[0].global_position + Vector3.UP * 0.2
	await _wait(5)
	_input.queue_interact()
	await _wait(5)
	_check("he can pick a new trap up again", _layer.traps().is_empty() and _player.bag.count(&"spike_trap") == 1)


func _test_traps() -> void:
	_task.task = _find_task(TaskConfig.Kind.TRAP_VICTIMS)
	_task.count = 0
	_task.is_done = false
	var kinds := _layer.rules.kinds
	_stand(Vector2(60, 60))
	var kills: int = _main.get_node("Exam").kills
	var spikes := _put_trap(kinds[0], Vector2(20, 30))
	await _wait(20)
	_check("a trap waits", spikes.uses_left == 3)
	var ghoul := _put_ghoul(Vector2(20, 30))
	await _wait(20)
	_check("spikes hurt a ghoul by 120 (%.0f left)" % ghoul.health.current, is_equal_approx(ghoul.health.current, 80.0))
	_check("they need a moment", spikes.uses_left == 2)
	for i in 400:
		if not is_instance_valid(ghoul) or ghoul.health.is_dead():
			break
		ghoul.global_position = spikes.global_position
		await physics_frame
	_check("the second time it dies, and it counts for Alex", _main.get_node("Exam").kills == kills + 1)
	var next := _put_ghoul(Vector2(20, 30))
	await _wait(400)
	_check("after three times the trap is used up", not is_instance_valid(spikes))
	next.queue_free()
	_pack._all.erase(next)

	var rune := _put_trap(kinds[1], Vector2(20, 40))
	await _wait(20)
	ghoul = _put_ghoul(Vector2(20.5, 40))
	var other := _put_ghoul(Vector2(23, 40))
	await _wait(12)
	_check("a frost rune hurts all close by", ghoul.health.current == 140.0 and other.health.current == 140.0)
	_check("and slows them", is_equal_approx(ghoul.speed_scale(), 0.35))
	_check("three victims do the trap task (%d)" % _task.count, _task.is_done)
	for one: Monster in [ghoul, other]:
		_pack._all.erase(one)
		one.queue_free()
	rune.queue_free()
	await _wait(3)


func _test_task_kinds() -> void:
	var head := Hit.new()
	head.headshot = true
	_begin_task(TaskConfig.Kind.HEADSHOTS)
	for i in 8:
		_player.gun.hit_landed.emit(head)
	_check("eight headshots", _task.is_done)
	_begin_task(TaskConfig.Kind.TREE_HEADSHOTS)
	_player.gun.hit_landed.emit(head)
	_check("a headshot from the ground is not one from a tree", _task.count == 0)
	_player.climber.pose = Climber.Pose.SITTING
	for i in 3:
		_player.gun.hit_landed.emit(head)
	_player.climber.pose = Climber.Pose.GROUND
	_check("three from a tree", _task.is_done)
	var ghoul := _put_ghoul(Vector2(20, 30))
	_begin_task(TaskConfig.Kind.FLYTRAP_BITES)
	(_main.get_node("Flytraps") as Flytraps).traps[0].bit.emit(ghoul)
	_check("a monster in a flytrap", _task.is_done)
	_begin_task(TaskConfig.Kind.DAY_KILLS)
	ghoul.health.lose(10000.0)
	_check("a kill by day", _task.count == 1)
	_begin_task(TaskConfig.Kind.KILLS, &"ghoul")
	_put_ghoul(Vector2(20, 30)).health.lose(10000.0)
	_check("a ghoul", _task.count == 1)
	_check("the text shows how far he is: " + _task.text(), "1 of 6" in _task.text())


func _test_save() -> void:
	_put_trap(_layer.rules.kinds[1], Vector2(15, 20)).uses_left = 1
	var order := _task._order.duplicate()
	var id := _task.task.id
	_main.keep_morning()
	for trap in _layer.traps():
		trap.free()
	_task._shuffle()
	_task.count = 0
	_task.task = null
	Game.restore_morning(_main.saved_nodes())
	await _wait(3)
	var traps := _layer.traps()
	_check("traps come back in the morning", traps.size() == 1 and traps[0].config.id == &"frost_rune" and traps[0].uses_left == 1)
	_check("so does the task", _task.task.id == id and _task.count == 1 and _task._order == order)


func _test_dawn(owl: Owl) -> void:
	var reports: Array[Dictionary] = []
	_main.get_node("Exam").dawned.connect(func(report: Dictionary) -> void: reports.append(report))
	_player.health.max_health = 1000000.0
	_player.health.heal(1000000.0)
	_said.clear()
	_begin_task(TaskConfig.Kind.HUNT, &"stag")
	while _clock.phase != GameClock.Phase.EVENING:
		_clock.skip_to_next_phase()
	_check("in the evening he warns Alex", _said.size() == 1 and _said[0] == _pack.plan().warning)
	_clock.skip_to_next_phase()
	await _wait(240)
	_check("at night he is gone", not owl.is_here and not owl.get_node("Bird").visible)
	for monster in _pack.living():
		monster.health.lose(1000000.0)
	await _wait(5)
	(_main.get_node("House") as House).strike(100.0, Vector3(0, 1, 5), false)
	_said.clear()
	var old := _task.task
	_clock.sleep_until_morning()
	await _wait(5)
	_check("the dawn report comes", reports.size() == 1 and _main.get_node("Hud/DawnReport").visible)
	var report := reports[0]
	_check("with kills, coins and house damage (%d, %d, %.0f)" % [report.kills, report.coins, report.house_damage],
			report.kills >= 13 and report.coins > 100 and report.house_damage == 100.0)
	_check("a new day brings a new task", _task.task != old and _task.count == 0 and not _task.is_done)
	_check("he mentions the old one", _said.size() == 1)
	await _wait(260)
	_check("he is back and has news", owl.is_here and _said.size() == 3)
	_check("new animals have come", _wildlife.living().size() >= 15)


func _begin_task(kind: TaskConfig.Kind, target := &"") -> void:
	_task.task = _find_task(kind, target)
	_task.count = 0
	_task.is_done = false


func _find_task(kind: TaskConfig.Kind, target := &"") -> TaskConfig:
	for task in _task.config.tasks:
		if task.kind == kind and (target == &"" or task.target == target):
			return task
	return null


func _spawn(id: StringName, spot: Vector2) -> Animal:
	for kind in _wildlife.config.kinds:
		if kind.id == id:
			return _wildlife.spawn(kind, spot)
	return null


func _put_trap(kind: TrapConfig, spot: Vector2) -> Trap:
	return _layer.place(kind, Vector3(spot.x, _ground.height_at(spot.x, spot.y), spot.y), 0.0)


func _put_ghoul(spot: Vector2) -> Monster:
	return _pack._spawn(load("res://data/monsters/ghoul.tres"), Vector3(spot.x, _ground.height_at(spot.x, spot.y), spot.y))


func _shoot(animal: Animal, damage: float) -> void:
	var hit := Hit.new()
	hit.damage = damage
	animal.health.apply_hit(hit)


func _stand(spot: Vector2) -> void:
	_player.global_position = Vector3(spot.x, _ground.height_at(spot.x, spot.y) + 0.1, spot.y)
	_player.velocity = Vector3.ZERO


func _gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _check(what: String, passed: bool) -> void:
	print("%s  %s" % ["ok  " if passed else "FAIL", what])
	if not passed:
		_failures += 1
