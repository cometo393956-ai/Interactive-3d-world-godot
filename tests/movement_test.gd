extends SceneTree
## Headless check of Milestone 1. Drives the real player through PlayerInput.
## Run: godot --headless --fixed-fps 60 --script res://tests/movement_test.gd

var _player: Player
var _input: PlayerInput
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_player = main.get_node("Player")
	# Swap the keyboard for a scripted input, as an Android version would.
	_input = PlayerInput.new()
	_player.add_child(_input)
	_player.input = _input
	var config := _player.config

	await _wait(60)
	_check("stands on the snow", _player.is_on_floor() and absf(_player.position.y) < 0.1)

	await _place(Vector3(10, 0.1, 10), 0.0)
	_check("walk speed", await _speed_is(config.walk_speed))
	_input.sprint = true
	_check("sprint speed", await _speed_is(config.sprint_speed))
	_input.sprint = false
	_input.crouch = true
	_check("crouch speed", await _speed_is(config.crouch_speed))
	_input.move = Vector2.ZERO
	_input.crouch = false
	await _wait(30)
	_check("stands up again", not _player.is_crouching)

	await _place(Vector3(10, 0.1, 10), 0.0)
	var top := 0.0
	_input.queue_jump()
	for i in 60:
		await physics_frame
		top = maxf(top, _player.position.y)
	_check("jump height (%.2f m)" % top, absf(top - config.jump_height) < 0.15 and _player.is_on_floor())

	await _place(Vector3(-3.5, 0.1, 12), 0.0)
	await _walk(240)
	# Outer wall face is z 4.0, plus the 0.35 m body radius.
	_check("house wall stops the player (z %.2f)" % _player.position.z, absf(_player.position.z - 4.35) < 0.05)

	await _place(Vector3(0, 0.1, 11), 0.0)
	await _walk_to(Vector2(0, 2.8))
	_check("the front door is shut", _player.position.z > 4.2)
	_input.queue_interact()
	await _wait(30)
	await _walk_to(Vector2(0, 2.8))
	_check("E opens it and he enters", _at(Vector3(0, 0.4, 2.8)))
	await _walk_to(Vector2(3.6, 0.5))
	_check("reaches the kitchen", _at(Vector3(3.6, 0.4, 0.5)))
	await _walk_to(Vector2(1.6, 0.5))
	await _walk_to(Vector2(1.6, -3.15))
	await _walk_to(Vector2(-4.0, -3.15))
	_check("climbs the stairs (y %.2f)" % _player.position.y, _at(Vector3(-4.0, 3.4, -3.15)))
	await _walk_to(Vector2(-4.0, -1.5))
	await _walk_to(Vector2(0, 2.0))
	await _walk_to(Vector2(0, 6.0))
	_check("reaches the balcony", _at(Vector3(0, 3.4, 6.0)))
	await _walk(120, PI)
	_check("balcony rail holds", _player.position.z < 7.0 and _player.position.y > 3.3)

	_input.sprint = true
	_player.health.setup(1000000.0) # The clouds there would kill him.
	await _place(Vector3(470, 30, 470), -PI * 0.75)
	await _walk(1200, -PI * 0.75)
	_check("the end of the land holds", _player.position.x > 480.0 and _player.position.x < 499.0 and _player.position.z < 499.0 and _player.position.y > -40.0)

	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _check(label: String, passed: bool) -> void:
	print("%s  %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _place(at: Vector3, yaw: float) -> void:
	_input.move = Vector2.ZERO
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	_player._camera_rig.yaw = yaw
	await _wait(30)


func _walk(ticks: int, yaw := 0.0) -> void:
	_player._camera_rig.yaw = yaw
	_input.move = Vector2(0, 1)
	await _wait(ticks)
	_input.move = Vector2.ZERO
	await _wait(10)


func _walk_to(target: Vector2) -> void:
	for i in 300:
		var gap := target - Vector2(_player.position.x, _player.position.z)
		if gap.length() < 0.15:
			break
		_player._camera_rig.yaw = atan2(-gap.x, -gap.y)
		_input.move = Vector2(0, minf(1.0, gap.length()))
		await physics_frame
	_input.move = Vector2.ZERO
	await _wait(10)


func _speed_is(expected: float) -> bool:
	_input.move = Vector2(0, 1)
	await _wait(30)
	var speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	print("      %.2f m/s, expected %.2f" % [speed, expected])
	return absf(speed - expected) < 0.1


func _at(expected: Vector3) -> bool:
	return _player.position.distance_to(expected) < 0.4
