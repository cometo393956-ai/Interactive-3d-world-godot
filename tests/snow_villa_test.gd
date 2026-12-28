extends SceneTree
## Headless check of the snow steps, pumpkins, planting, villa and its fog.
## Run: godot --headless --fixed-fps 60 --script res://tests/snow_villa_test.gd

var _main: Node
var _player: Player
var _input: PlayerInput
var _rig: CameraRig
var _steps: SnowSteps
var _prints: Footprints
var _spray: SnowSpray
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_player = _main.get_node("Player")
	_input = PlayerInput.new()
	_player.add_child(_input)
	_player.input = _input
	_rig = _player.get_node("CameraRig")
	_steps = _player.get_node("SnowSteps")
	_prints = _steps.get_node("Footprints")
	_spray = _steps.get_node("Spray")
	await _test_steps()
	await _test_landing()
	await _test_no_prints_indoors()
	await _test_fading()
	await _test_pumpkins()
	_test_land()
	await _test_villa()
	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _test_steps() -> void:
	await _put(Vector3(3, 0.1, 14))
	await _wait(30)
	var before := _prints.count
	await _wait(60)
	_check("standing still leaves no prints", _prints.count == before)
	var walk := await _move_for(180, false)
	_check("walking: 8 to 14 prints in 3 s (%d)" % walk.prints, walk.prints >= 8 and walk.prints <= 14)
	_check("walking: small puffs (%d)" % walk.snow, walk.snow > 0)
	_check("walking: footstep sound", walk.sound)
	await _put(Vector3(3, 0.1, 14))
	var run := await _move_for(180, true)
	_check("running: long strides (%d prints in 3 s)" % run.prints, run.prints >= 6 and run.prints < walk.prints)
	_check("running throws up more snow per step", run.snow / run.prints > 2 * walk.snow / walk.prints)
	_check("steps are silent when he stands", not await _makes_sound(90))
	_input.crouch = true
	await _wait(20)
	var sneak := await _move_for(120, false)
	_input.crouch = false
	_check("sneaking leaves prints too (%d)" % sneak.prints, sneak.prints > 0)


func _test_landing() -> void:
	await _put(Vector3(3, 0.1, 14))
	await _wait(60)
	var step_snow := _steps.config.run_puffs + _steps.config.run_clumps
	var before := _spray.total
	var landings: Array[float] = []
	_steps.landed.connect(landings.append)
	_input.queue_jump()
	await _wait(90)
	_check("a jump lands once", landings.size() == 1)
	_check("landing throws up more than a running step", _spray.total - before > 2 * step_snow)
	await _put(Vector3(3, 5.0, 14))
	await _wait(120)
	_check("a longer fall lands harder", landings.size() == 2 and landings[1] > landings[0])


func _test_no_prints_indoors() -> void:
	await _put(Vector3(-3.0, 0.5, 1.5))
	await _wait(20)
	var indoors := await _move_for(60, false)
	_check("no prints or snow indoors", indoors.prints == 0 and indoors.snow == 0)


func _test_fading() -> void:
	var life := _steps.config.print_life
	_check("prints are there at first", _prints.visible_prints() > 0)
	await _put(Vector3(-3.0, 0.5, 1.5))
	await _wait(roundi(life * 60.0) + 60)
	_check("all prints have faded after %d s" % life, _prints.visible_prints() == 0)


func _test_pumpkins() -> void:
	var pumpkins := _main.get_node("Pumpkins").get_children()
	_check("8 to 10 pumpkins near the house (%d)" % pumpkins.size(), pumpkins.size() >= 8 and pumpkins.size() <= 10 \
			and pumpkins.all(func(p: Pumpkin) -> bool: return p.global_position.length() < 14.0))
	var pumpkin: Pumpkin = _main.get_node("Pumpkins/StepRight")
	await _put(Vector3(3.5, 0.1, 13.0))
	var gun: Gun = _player.get_node("Gun")
	_input.aim = true
	await _wait(60)
	for shot in pumpkin.config.shots_to_break:
		_look_at(pumpkin.global_position + Vector3.UP * (0.2 + 0.06 * shot))
		await _wait(3)
		_input.fire = true
		await _wait(2)
		_input.fire = false
		await _wait(roundi(60.0 / gun.config.shots_per_second) + 4)
		if shot == 0:
			var look: ShaderMaterial = pumpkin._skin.get_surface_override_material(0)
			_check("the first shot leaves a hole, not a wreck", pumpkin.shots == 1 and not pumpkin.is_broken \
					and look != null and look.get_shader_parameter("hole_count") == 2)
			_check("the other pumpkins stay whole", pumpkins.all(func(p: Pumpkin) -> bool: return p == pumpkin or p.shots == 0))
	_input.aim = false
	_check("shot %d breaks it" % pumpkin.config.shots_to_break, pumpkin.is_broken)
	await _wait(roundi(pumpkin.config.settle_time * 60.0) + 20)
	var pieces := pumpkin.find_children("*", "RigidBody3D", false, false)
	var start := pumpkin.global_position
	var far := pieces.filter(func(p: RigidBody3D) -> bool: return p.global_position.distance_to(start) > 0.25).size()
	_check("it is in %d pieces, %d of them scattered" % [pieces.size(), far], pieces.size() >= 8 and far >= 4)
	var ground: TestGround = _main.get_node("TestGround")
	var lowest := INF
	for piece: RigidBody3D in pieces:
		var part: MeshInstance3D = piece.find_children("*", "MeshInstance3D", false, false)[0]
		var middle := part.to_global(part.get_aabb().get_center())
		lowest = minf(lowest, middle.y - ground.height_at(middle.x, middle.z))
	_check("the pieces lie on the ground (lowest %.2f m)" % lowest, lowest > -0.08)
	_check("and they lie still", pieces.all(func(p: RigidBody3D) -> bool: return p.freeze))
	_check("pulp and seeds landed (%d)" % pumpkin._bits.landed, pumpkin._bits.landed >= pumpkin.config.break_bits)


func _test_land() -> void:
	_check("no practice dummies in the game", root.find_children("*", "Target", true, false).is_empty() \
			and not _main.has_node("TargetRange"))
	var ground: TestGround = _main.get_node("TestGround")
	var trees := 0
	var bushes := 0
	for patch: MultiMeshInstance3D in ground.find_children("*", "MultiMeshInstance3D", false, false):
		var name_: String = patch.multimesh.mesh.resource_path + patch.multimesh.mesh.resource_name
		if "bushes" in name_:
			bushes += patch.multimesh.instance_count
		elif "firs" in name_ and "far" not in name_:
			trees += patch.multimesh.instance_count
	_check("many more trees (%d)" % trees, trees > 400)
	_check("snowy bushes (%d)" % bushes, bushes > 300)


func _test_villa() -> void:
	var villa: Villa = _main.get_node("Villa")
	var tallest := 0.0
	for part: MeshInstance3D in villa.get_node("Building/Model").get_children():
		tallest = maxf(tallest, part.get_aabb().end.y)
	_check("the villa is tall (%.0f m)" % tallest, tallest > 25.0)
	_check("dead trees stand inside its walls", villa.get_node("Yard/Trees").get_children().all(
			func(t: MeshInstance3D) -> bool: return t.mesh != null and villa.contains(t.global_position)))
	var fog: LowFog = villa.get_node("Fog")
	var clock: GameClock = _main.get_node("Clock")
	clock.advance(fposmod(12.0 - clock.hour, 24.0))
	await _wait(30)
	var by_day := fog.thickness
	clock.advance(fposmod(23.0 - clock.hour, 24.0))
	await _wait(30)
	_check("purple fog by day, thicker at night (%.2f, %.2f)" % [by_day, fog.thickness], by_day > 0.1 and fog.thickness > by_day * 1.5)


## Walks on ahead. Returns the prints made, the snow thrown and if it sounded.
func _move_for(ticks: int, sprint: bool) -> Dictionary:
	var prints := _prints.count
	var snow := _spray.total
	var sound := false
	_input.move = Vector2(0, 1)
	_input.sprint = sprint
	for i in ticks:
		await physics_frame
		sound = sound or _steps.get_node("StepSound").playing
	_input.move = Vector2.ZERO
	_input.sprint = false
	return {"prints": _prints.count - prints, "snow": _spray.total - snow, "sound": sound}


func _makes_sound(ticks: int) -> bool:
	await _wait(45)
	var steps: Array[bool] = []
	var listen := func(running: bool) -> void: steps.append(running)
	_steps.stepped.connect(listen)
	await _wait(ticks)
	_steps.stepped.disconnect(listen)
	return not steps.is_empty()


func _look_at(point: Vector3) -> void:
	var gap := (point - _player.eye_position()).normalized()
	_rig.pitch = asin(gap.y)
	_rig.yaw = atan2(-gap.x, -gap.z)


func _put(at: Vector3) -> void:
	_player.position = at
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await _wait(5)


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
