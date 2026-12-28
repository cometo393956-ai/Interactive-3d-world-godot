extends SceneTree
## Headless check of Milestone 6: the models have their clips, and Alex and
## a ghoul move, aim, get hurt and die in them.
## Run: godot --headless --fixed-fps 60 --script res://tests/models_test.gd

const ALEX_CLIPS: Array[String] = ["Idle", "Walk", "Run", "Sprint", "CrouchIdle", "CrouchWalk", "Air",
		"Aim", "AimUp", "AimDown", "ShootAdd", "Reload", "HitAdd", "Death"]
const GHOUL_CLIPS: Array[String] = ["Idle", "Walk", "Run", "Attack", "AttackLeft", "HitAdd", "HitHeadAdd", "Death", "DeathThrown"]
const CHECKS := 13

var _player: Player
var _input: PlayerInput
# These tests are about ghouls.
var _nights: VillaConfig = preload("res://tests/ghoul_nights.gd").use()
var _failures := 0
var _done := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_player = main.get_node("Player")
	_input = PlayerInput.new()
	_player.add_child(_input)
	_player.input = _input
	await main.get_node("NavGround").walkable
	await _wait(60)
	await _check_ghoul(main)
	await _check_alex()
	if _done != CHECKS: # A script error cut the run short.
		_failures += CHECKS - _done
	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _check_alex() -> void:
	var body: Node3D = _player.get_node("Visual/Alex")
	var bones: Skeleton3D = body.find_child("Skeleton3D")
	_check("Alex has every clip", _has_clips(body, ALEX_CLIPS))
	_check("he stands on the ground", absf(_height(bones, "ball_l")) < 0.08)
	_check("both hands are on the rifle", _bone(bones, "hand_l").distance_to(_bone(bones, "hand_r")) < 0.5)
	var muzzle: Node3D = _player.get_node("Visual/Hand").muzzle
	_check("the rifle is in his right hand", muzzle.global_position.distance_to(_bone(bones, "hand_r")) < 1.0)

	_input.move = Vector2(0, 1)
	_check("his legs run", await _swing_of(bones, "foot_l") > 0.5)
	_input.move = Vector2.ZERO
	await _wait(40)
	var standing := _height(bones, "head")
	_input.crouch = true
	await _wait(50)
	_check("he crouches by bending (%.2f m lower)" % (standing - _height(bones, "head")), standing - _height(bones, "head") > 0.25)
	_input.crouch = false
	await _wait(50)

	_input.fire = true
	await _wait(30)
	var aim := -muzzle.global_basis.z
	var view := -_player.get_node("CameraRig").view_basis().z as Vector3
	_check("firing from the hip points the rifle ahead (%.0f degrees off)" % rad_to_deg(aim.angle_to(view)), aim.angle_to(view) < deg_to_rad(20.0))
	_input.fire = false
	await _wait(60)

	var blow := Hit.new()
	blow.damage = 1000.0
	_player.take_hit(blow)
	await _wait(150)
	_check("he falls when he dies (head at %.2f m)" % _height(bones, "head"), _height(bones, "head") < 0.5)


func _check_ghoul(main: Node) -> void:
	var ghoul: Monster = main.find_children("*", "Monster", true, false)[0]
	var body: MonsterBody = ghoul.get_node("Body")
	var bones: Skeleton3D = body.find_child("Skeleton3D", true, false)
	_check("a ghoul has every clip", _has_clips(body, GHOUL_CLIPS))
	ghoul.set_physics_process(false)
	ghoul.get_node("Agent").avoidance_enabled = false
	await _wait(10)
	var head: Node3D = body.get_node("HeadHurtbox")
	_check("shots at its head find its head", head.global_position.distance_to(_bone(bones, "head")) < 0.2)
	_check("its eyes glow red when it hunts", _eyes(body, bones, true) == body.angry_eyes)

	var top := 0.0
	var reach := INF
	for i in 72:
		body.swing(i / 60.0, 0.5, 1.2)
		await physics_frame
		for hand: String in ["hand_l", "hand_r"]:
			top = maxf(top, ghoul.to_local(_bone(bones, hand)).y)
			if absi(i - 31) < 3:
				reach = minf(reach, ghoul.to_local(_bone(bones, hand)).z)
	_check("claws go up (%.2f m) and strike ahead (%.2f m)" % [top, -reach], top > 1.4 and reach < -0.5)

	var shot := Hit.new()
	shot.damage = 1000.0
	ghoul.health.apply_hit(shot)
	await _wait(150)
	_check("it falls when it dies", ghoul.to_local(_bone(bones, "head")).y < 0.5)


func _eyes(body: MonsterBody, bones: Skeleton3D, hunts: bool) -> Material:
	body.show_mood(hunts)
	var mesh: MeshInstance3D = bones.find_children("*", "MeshInstance3D", true, false)[0]
	for i in mesh.mesh.get_surface_count():
		if mesh.mesh.surface_get_material(i).resource_name == body.eye_material:
			return mesh.get_surface_override_material(i)
	return null


func _has_clips(body: Node, clips: Array[String]) -> bool:
	var player: AnimationPlayer = body.find_child("AnimationPlayer", true, false)
	return clips.all(func(clip: String) -> bool: return player.has_animation(clip))


## How far a bone travels back and forth in the model's own space.
func _swing_of(bones: Skeleton3D, bone: String) -> float:
	await _wait(30)
	var low := INF
	var high := -INF
	for i in 90:
		await process_frame
		var z := bones.get_bone_global_pose(bones.find_bone(bone)).origin.z
		low = minf(low, z)
		high = maxf(high, z)
	return high - low


func _bone(bones: Skeleton3D, bone: String) -> Vector3:
	return bones.global_transform * bones.get_bone_global_pose(bones.find_bone(bone)).origin


## Height above the player's feet.
func _height(bones: Skeleton3D, bone: String) -> float:
	return _bone(bones, bone).y - _player.global_position.y


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _check(what: String, passed: bool) -> void:
	print("%s  %s" % ["ok  " if passed else "FAIL", what])
	_done += 1
	if not passed:
		_failures += 1
