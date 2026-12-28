extends SceneTree
## Headless check of Milestone 2: aiming, Ember Rifle, targets, hit feedback.
## Run: godot --headless --fixed-fps 60 --script res://tests/combat_test.gd

const YARD := Vector3(3, 0.1, 14)
const BALCONY := Vector3(0, 3.5, 6.3)

var _player: Player
var _rig: CameraRig
var _gun: Gun
var _input: PlayerInput
var _range: Node
var _failures := 0
var _shots := 0
var _hits: Array[Hit] = []
var _kills := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_player = main.get_node("Player")
	_rig = _player.get_node("CameraRig")
	_gun = _player.gun
	_player.bag.crystals = 100000 # Ammo is limited in the game, not in this test.
	# The game has no dummies any more, so the test brings its own.
	_range = load("res://scenes/targets/target_range.tscn").instantiate()
	_range.ground = main.get_node("TestGround")
	main.add_child(_range)
	_gun.fired.connect(func(_end: Vector3, _normal: Vector3, _hit: bool) -> void: _shots += 1)
	_gun.hit_landed.connect(func(hit: Hit) -> void: _hits.append(hit))
	_gun.kill_landed.connect(func(_hit: Hit) -> void: _kills += 1)
	await _wait(30)

	await _test_bindings()
	_input = PlayerInput.new()
	_player.add_child(_input)
	_player.input = _input
	await _test_aiming()
	await _test_sight_lines()
	await _test_damage()
	await _test_hip_fire()
	await _test_magazine()
	await _test_walls()

	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


## Real mouse and key events, through the project's input map.
func _test_bindings() -> void:
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _wait(2)
	_mouse(MOUSE_BUTTON_LEFT, false)
	await _wait(30)
	_check("a click fires from the hip, in third person", _shots == 1 and _rig.aim_blend == 0.0)
	_shots = 0
	_mouse(MOUSE_BUTTON_RIGHT, true)
	await _wait(20)
	_check("right mouse aims", _player.is_ready_to_fire())
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _wait(3)
	_mouse(MOUSE_BUTTON_LEFT, false)
	await _wait(20)
	_check("left mouse fires once per click", _shots == 1)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_R
	key.pressed = true
	Input.parse_input_event(key)
	await _wait(3)
	_check("R reloads", _gun.is_reloading())
	_mouse(MOUSE_BUTTON_RIGHT, false)
	await _wait(roundi(_gun.config.reload_time * 60.0) + 10)
	_check("magazine is full again", _gun.ammo == _gun.config.magazine_size)
	_check("releasing returns to third person", _rig.aim_blend == 0.0)


func _test_aiming() -> void:
	await _stand(YARD)
	var target := _target("Near")
	_look_at(target.global_position + Vector3.UP * 1.1, _rig.camera.global_position)
	await _wait(5)
	_look_at(target.global_position + Vector3.UP * 1.1, _rig.camera.global_position)
	await _wait(5)
	var third := _rig.camera.global_position.distance_to(_player.global_position)
	_input.aim = true
	await _wait(40)
	var eye := _player.global_position + Vector3.UP * _player.pivot_height()
	_check("aiming is first person", third > 2.0 and _rig.camera.global_position.distance_to(eye) < 0.05)
	_check("body hidden, rifle shown", not _player.get_node("Visual").visible \
			and _rig.get_node("Camera/ViewModel").visible)
	_check("zooms in", is_equal_approx(_rig.camera.fov, _gun.config.aim_field_of_view))
	_check("crosshair stays on the spot chosen in third person", _collider_ahead() == target.get_node("Pivot/BodyHurtbox"))
	_input.sprint = true
	_input.move = Vector2(1, 0)
	await _wait(30)
	var speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	_check("moves slowly while aiming (%.1f m/s)" % speed, absf(speed - _player.config.aim_speed) < 0.1)
	_input.sprint = false
	_input.move = Vector2.ZERO


func _test_sight_lines() -> void:
	for place: Vector3 in [YARD, BALCONY]:
		await _stand(place)
		_input.aim = true
		await _wait(20)
		var blocked: Array[String] = []
		for target: Target in _range.get_children():
			for part: String in ["BodyHurtbox", "HeadHurtbox"]:
				# A sliding target may be passing in front, so give it time.
				var clear := false
				for i in 120:
					_look_at(target.get_node("Pivot/" + part).global_position, _player.eye_position())
					clear = _collider_ahead() == target.get_node("Pivot/" + part)
					if clear:
						break
					await physics_frame
				if not clear:
					blocked.append("%s %s" % [target.name, part])
		_check("every target can be hit from the %s %s" % ["yard" if place == YARD else "balcony", blocked], blocked.is_empty())
		var ground := _range.get("ground") as TestGround
		var hidden := 0
		for i in 400:
			for target_name: String in ["NearMoving", "MiddleMoving"]:
				_look_at(_target(target_name).get_node("Pivot/BodyHurtbox").global_position, _player.eye_position())
				if _collider_ahead() == ground:
					hidden += 1
			await physics_frame
		_check("no hill hides a sliding target on its way (%d ticks)" % hidden, hidden == 0)


func _test_damage() -> void:
	await _stand(YARD)
	_input.aim = true
	await _wait(20)
	var config := _gun.config
	var target := _target("Near")
	var health := target.health

	await _shoot(target, "BodyHurtbox")
	_check("body shot damage", _hits.size() == 1 and not _hits[0].headshot \
			and absf(health.max_health - health.current - config.damage) < 1.0)
	_check("recoil lifts the view", _rig.view_basis().get_euler().x > _rig.pitch + 0.005)
	_check("target rocks away and catches fire", target._lean.length() > 0.01 \
			and health.is_burning() and target.get_node("Pivot/Embers").emitting)
	await _wait(roundi(config.burn_duration * 60.0) + 30)
	var expected := config.damage + config.burn_damage_per_second * config.burn_duration
	_check("burn adds up and stops (%.0f damage)" % (health.max_health - health.current),
			absf(health.max_health - health.current - expected) < 0.5 and not health.is_burning())
	_check("view and target settle", absf(_rig.view_basis().get_euler().x - _rig.pitch) < 0.002 and target._lean.length() < 0.01)

	_kills = 0
	health.revive()
	await _shoot(target, "HeadHurtbox")
	_check("headshot does more", _hits[-1].headshot and is_equal_approx(_hits[-1].damage, config.damage * config.headshot_multiplier * (config.critical_multiplier if _hits[-1].critical else 1.0)))
	while not health.is_dead():
		await _shoot(target, "HeadHurtbox")
		await _wait(12)
	await _wait(40)
	_check("dies once and falls over", _kills == 1 and target._lean.length() > 1.4)
	var before := _hits.size()
	await _wait(roundi(target.config.reset_time * 60.0) + 60)
	_check("stands up with full health", health.current == health.max_health and target._lean.length() < 0.02 and _hits.size() == before)

	_kills = 0
	health.current = config.damage + 5.0
	await _shoot(target, "BodyHurtbox")
	_check("survives the shot", not health.is_dead())
	await _wait(120)
	_check("burning can finish it and counts as a kill", health.is_dead() and _kills == 1)

	var moving := _target("NearMoving")
	var low := INF
	var high := -INF
	for i in 480:
		await physics_frame
		low = minf(low, moving.global_position.x)
		high = maxf(high, moving.global_position.x)
	_check("moving target slides (%.1f m)" % (high - low), absf(high - low - moving.config.move_distance * 2.0) < 0.2)


func _test_hip_fire() -> void:
	await _stand(YARD)
	await _wait(120)
	var target := _target("Near")
	target.health.setup(100000.0)
	var visual: Node3D = _player.get_node("Visual")

	# Face the house, then click at the target behind Alex's back.
	_look_at(Vector3(3, 1, 0), YARD)
	_input.move = Vector2(0, 1)
	await _wait(20)
	_input.move = Vector2.ZERO
	await _wait(10)
	await _aim_camera(target)
	_check("Alex starts out facing away", absf(angle_difference(visual.rotation.y, _rig.yaw)) > 2.0)
	_shots = 0
	_input.fire = true
	await physics_frame
	await physics_frame
	_input.fire = false
	await _wait(20)
	_check("a short click still fires once, after he turns", _shots == 1 \
			and absf(angle_difference(visual.rotation.y, _rig.yaw)) < 0.1)
	_check("stays in third person with Alex visible", _rig.aim_blend == 0.0 and visual.visible)

	# Without spread the shot must land exactly where the crosshair points.
	var config := _gun.config
	var spread := config.hip_spread
	var recoil := config.recoil_up
	var side := config.recoil_side
	config.hip_spread = 0.0
	# Recoil would move the camera before the shot is measured.
	config.recoil_up = 0.0
	config.recoil_side = 0.0
	var ends: Array[Vector3] = []
	var record := func(end: Vector3, _normal: Vector3, _hit: bool) -> void: ends.append(end)
	_gun.fired.connect(record)
	var hits := _hits.size()
	await _aim_camera(target)
	await _click()
	_check("the shot goes where the crosshair points", _hits.size() == hits + 1 \
			and _rig.camera.unproject_position(ends[0]).distance_to(root.get_visible_rect().size * 0.5) < 3.0)

	config.hip_spread = spread
	var widest := 0.0
	for i in 40:
		await _aim_camera(target)
		ends.clear()
		var seen := _rig.camera.global_position
		var forward := -_rig.view_basis().z
		await _click()
		widest = maxf(widest, rad_to_deg(forward.angle_to(ends[0] - seen)))
	_check("spread stays inside the crosshair (widest %.1f of %.1f degrees)" % [widest, spread],
			widest > spread * 0.6 and widest < spread + 0.6)
	config.recoil_up = recoil
	config.recoil_side = side
	_gun.fired.disconnect(record)

	_rig._recoil = Vector2.ZERO
	_player.is_aiming = false
	_player._on_gun_fired(Vector3.ZERO, Vector3.UP, false)
	var hip := _rig._recoil.x
	_rig._recoil = Vector2.ZERO
	_player.is_aiming = true
	_player._on_gun_fired(Vector3.ZERO, Vector3.UP, false)
	_check("more recoil than aiming", hip > _rig._recoil.x * 1.3)

	_input.sprint = true
	_input.fire = true
	_input.move = Vector2(0, -1)
	await _wait(30)
	_check("can walk backwards while firing forward", absf(_player.velocity.length() - _player.config.walk_speed) < 0.3 \
			and absf(angle_difference(visual.rotation.y, _rig.yaw)) < 0.1)
	_input.fire = false
	_input.sprint = false
	_input.move = Vector2.ZERO
	target.health.setup(target.config.max_health)
	await _wait(20)
	_input.aim = true
	await _wait(20)


func _aim_camera(target: Target) -> void:
	while _gun.is_reloading() or _gun._cooldown > 0.0:
		await physics_frame
	_rig._recoil = Vector2.ZERO
	# The camera moves as it turns, so close in on the target.
	for i in 6:
		_look_at(target.global_position + Vector3.UP * 1.1, _rig.camera.global_position)
		await physics_frame
		await process_frame


func _click() -> void:
	var before := _shots
	_input.fire = true
	for i in 120:
		await physics_frame
		if _shots > before:
			break
	_input.fire = false


func _test_magazine() -> void:
	await _wait(120)
	_input.queue_reload()
	await _wait(120)
	_look_at(_player.position + Vector3(0, 40, 40), _player.position)
	_shots = 0
	_input.fire = true
	await _wait(61)
	_check("steady fire rate (%d in 1 s)" % _shots, absi(_shots - roundi(_gun.config.shots_per_second)) <= 1)
	while _gun.ammo > 0:
		await physics_frame
	await _wait(20)
	_check("magazine size, then reloads by itself", _shots == _gun.config.magazine_size and _gun.is_reloading())
	_input.fire = false
	await _wait(120)
	_check("reload fills the magazine", _gun.ammo == _gun.config.magazine_size)
	await _wait(60)
	_check("effects clean up", root.find_children("*", "Tracer", true, false).is_empty() \
			and root.find_children("*", "Impact", true, false).is_empty())


func _test_walls() -> void:
	# Behind the house, with the house between Alex and the target.
	await _stand(Vector3(-3, 0.1, -12))
	_input.aim = true
	await _wait(20)
	var before := _hits.size()
	await _shoot(_target("Near"), "BodyHurtbox")
	_check("walls stop shots", _hits.size() == before)


func _check(label: String, passed: bool) -> void:
	print("%s  %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _target(target_name: String) -> Target:
	return _range.get_node(target_name)


func _stand(at: Vector3) -> void:
	_input.aim = false
	_input.fire = false
	_input.move = Vector2.ZERO
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	await _wait(40)


func _look_at(point: Vector3, from: Vector3) -> void:
	var gap := (point - from).normalized()
	_rig.pitch = asin(gap.y)
	_rig.yaw = atan2(-gap.x, -gap.z)


func _shoot(target: Target, part: String) -> void:
	while _gun.is_reloading():
		await physics_frame
	await _wait(40)
	_look_at(target.get_node("Pivot/" + part).global_position, _player.eye_position())
	var ammo := _gun.ammo
	_input.fire = true
	while _gun.ammo == ammo and not _gun.is_reloading():
		await physics_frame
	_input.fire = false
	await _wait(2)


func _collider_ahead() -> Object:
	var eye := _player.eye_position()
	var query := PhysicsRayQueryParameters3D.create(eye, eye - _rig.view_basis().z * 220.0, Gun.SHOT_MASK)
	query.collide_with_areas = true
	return _player.get_world_3d().direct_space_state.intersect_ray(query).get("collider")


func _mouse(button: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
