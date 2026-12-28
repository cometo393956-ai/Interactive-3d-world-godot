extends SceneTree
## Headless test of the places outside: the clouds at the edge, the lake,
## the swamp and the school portal. Run:
## godot --headless --fixed-fps 60 --script res://tests/world_test.gd

var _main: Node
var _player: Player
var _ground: TestGround
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.use_folder("user://test_world/")
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	current_scene = _main
	_player = _main.get_node("Player")
	_ground = _main.get_node("TestGround")
	await _wait(5)
	_check("the land is 1 km wide", is_equal_approx(_ground.config.size, 1000.0))
	var villa: Villa = _main.get_node("Villa")
	_check("the villa is 300 m away (%d m)" % villa.global_position.length(), absf(Vector2(villa.global_position.x, villa.global_position.z).length() - 300.0) < 12.0)
	await _test_clouds()
	await _test_lake()
	await _test_swamp()
	_test_portal()
	await _test_walking_out()
	Game.forget_folder()
	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _test_clouds() -> void:
	var border: CloudBorder = _main.get_node("CloudBorder")
	var hud: Node = _main.get_node("Hud")
	var white: ColorRect = hud.get_node("Cloud")
	await _stand(0, 400)
	var health := _player.health.current
	await _wait(120)
	_check("the land is safe before the clouds", border.depth == 0.0 and _player.health.current >= health)
	await _stand(0, 470)
	health = _player.health.current
	await _wait(60)
	var first := health - _player.health.current
	_check("the clouds drain his health (%.1f in a second)" % first, first > 2.0)
	_check("with a warning and white all around", white.visible and white.color.a > 0.05)
	await _stand(0, 490)
	health = _player.health.current
	await _wait(60)
	_check("deeper in it is worse", health - _player.health.current > first)
	await _stand(0, 400)
	await _wait(60)
	_check("out of them he is safe again", border.depth == 0.0)


## The clouds end him long before the land does.
func _test_walking_out() -> void:
	await _stand(0, 460)
	_player.look_along(PI)
	Input.action_press("move_forward")
	var gone := 0
	while not _player.is_dead() and gone < 3600:
		await physics_frame
		gone += 1
	Input.action_release("move_forward")
	_check("nobody walks off the land (z %.0f)" % _player.global_position.z, _player.is_dead() and absf(_player.global_position.z) < 505.0 and _player.global_position.y > -40.0)


func _test_lake() -> void:
	var lake: Node3D = _main.get_node("Lake")
	var spots: Array[float] = []
	for i in 24:
		var way := Vector2.from_angle(i * TAU / 24.0) * 45.0 * ((i % 4) + 1) / 4.0
		spots.append(_ground.height_at(lake.position.x + way.x, lake.position.z + way.y))
	_check("the lake is flat", spots.max() - spots.min() < 0.05 and absf(lake.position.y - spots[0]) < 0.05)
	_check("and lies lower than its shore", _ground.height_at(lake.position.x + 85.0, lake.position.z) > spots[0] + 0.5 or _ground.height_at(lake.position.x, lake.position.z + 85.0) > spots[0] + 0.5)


func _test_swamp() -> void:
	var swamp: Swamp = _main.get_node("Swamp")
	await _stand(swamp.position.x, swamp.position.z)
	await _wait(20)
	_check("the swamp slows him down", is_equal_approx(_player.ground_slows, swamp.config.slows))
	await _stand(0, 30)
	await _wait(20)
	_check("firm snow does not", is_equal_approx(_player.ground_slows, 1.0))


func _test_portal() -> void:
	var portal: SchoolPortal = _main.get_node("SchoolPortal")
	var words: Array[String] = []
	portal.spoke.connect(func(text: String) -> void: words.append(text))
	(portal.get_node("Use") as Interactable).used.emit()
	_check("the school portal is locked during the exam", words.size() == 1 and "ocked" in words[0] and portal.get_node("Chains").visible)


func _stand(x: float, z: float) -> void:
	_player.global_position = Vector3(x, _ground.height_at(x, z) + 0.1, z)
	_player.velocity = Vector3.ZERO
	await _wait(3)


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _check(label: String, passed: bool) -> void:
	print("%s  %s" % ["PASS" if passed else "FAIL", label])
	if not passed:
		_failures += 1
