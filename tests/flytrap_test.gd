extends SceneTree
## Headless check of Milestone 6B, giant flytraps: they warn, bite, can be
## shot, attack monsters and animals, and nobody gets stuck on them.
## Run: godot --headless --fixed-fps 60 --script res://tests/flytrap_test.gd

## Animals come in Milestone 9. This one only has what a flytrap looks for.
class StandIn extends CharacterBody3D:
	var health := Health.new()
	func _init() -> void:
		collision_layer = 8
		add_child(health)
		var shape := CollisionShape3D.new()
		shape.shape = SphereShape3D.new()
		shape.position.y = 0.5
		add_child(shape)
	func take_hit(hit: Hit) -> void:
		health.apply_hit(hit)

var _main: Node
var _player: Player
var _input: PlayerInput
var _rig: CameraRig
var _ground: TestGround
var _pack: VillaMonsters
var _clock: GameClock
var _traps: Array[Flytrap]
# These tests are about ghouls.
var _nights: VillaConfig = preload("res://tests/ghoul_nights.gd").use()
# Seconds for the 300 m from the villa to the house.
const WALK_TIME := 270.0

var _failures := 0
var _bites := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(8)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_player = _main.get_node("Player")
	_input = PlayerInput.new()
	_player.add_child(_input)
	_player.input = _input
	_player.bag.crystals = 100000
	_rig = _player.get_node("CameraRig")
	_ground = _main.get_node("TestGround")
	_pack = _main.get_node("VillaMonsters")
	_clock = _main.get_node("Clock")
	_traps = (_main.get_node("Flytraps") as Flytraps).traps
	_player.was_hit.connect(func(_hit: Hit) -> void: _bites += 1)
	while not _pack.is_ready:
		await physics_frame
	_test_places()
	await _test_bite(_traps[0])
	await _test_dodge(_traps[1])
	await _test_ghoul(_traps[2])
	await _test_animal(_traps[3])
	await _test_shots(_traps[4])
	await _test_ways_past()
	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _test_places() -> void:
	var villa := _ground.config.villa_position
	var near := _traps.filter(func(trap: Flytrap) -> bool: return _flat(trap.position).distance_to(villa) < 45.0).size()
	_check("%d flytraps, %d of them near the villa" % [_traps.size(), near], _traps.size() >= 6 and near * 2 > _traps.size() and near < _traps.size())
	var lane := func(trap: Flytrap) -> float:
		var way := villa.normalized()
		return absf(_flat(trap.position).dot(way.orthogonal())) if _flat(trap.position).length() < villa.length() else INF
	_check("they leave the attackers' way free", _traps.all(func(trap: Flytrap) -> bool: return lane.call(trap) > 7.0))
	_check("none close to the house", _traps.all(func(trap: Flytrap) -> bool: return trap.position.length() > 50.0))


func _test_bite(trap: Flytrap) -> void:
	await _put(_beside(trap, 15.0))
	await _wait(60)
	_check("it sits still with its jaws almost shut", trap.state == Flytrap.State.STILL and trap.gape < 0.2)
	var tall := _top(trap)
	await _put(_beside(trap, 5.5))
	await _wait(90)
	_check("it opens wide as a warning (%.1f m, then %.1f m tall)" % [tall, _top(trap)], trap.state == Flytrap.State.WARN and trap.gape > 0.9 and _top(trap) > tall and _top(trap) < 3.4)
	await _wait(120)
	_check("but it does not bite at 5.5 m", _bites == 0)
	var health := _player.health.current
	await _put(_beside(trap, 2.2))
	await _until(func() -> bool: return _bites > 0, 3.0)
	_check("it bites who gets too close (%.0f)" % (health - _player.health.current), _bites == 1 and is_equal_approx(health - _player.health.current, _config(trap).damage))
	await _put(_beside(trap, 16.0))
	await _wait(roundi(_config(trap).calm_time * 60.0) + 150)
	_check("and shuts when he is gone", trap.state == Flytrap.State.STILL and trap.gape < 0.25)
	_player.health.heal(100.0)


## He sees the head draw back and runs.
func _test_dodge(trap: Flytrap) -> void:
	_bites = 0
	await _put(_beside(trap, 2.8))
	await _until(func() -> bool: return trap.state == Flytrap.State.WINDUP, 3.0)
	var out := (_player.global_position - trap.global_position).normalized()
	_rig.yaw = atan2(-out.x, -out.z)
	_input.move = Vector2(0, 1)
	_input.sprint = true
	await _wait(45)
	_check("he can get away from a bite", _bites == 0)
	_input.move = Vector2.ZERO
	_input.sprint = false


func _test_ghoul(trap: Flytrap) -> void:
	await _put(Vector3(3, 0.1, 14))
	var ghoul := _pack.living()[0]
	var others := _pack.living().slice(1)
	ghoul.set_physics_process(false)
	ghoul.global_position = _beside(trap, 2.0)
	ghoul.reset_physics_interpolation()
	await _until(func() -> bool: return ghoul.health.current < ghoul.health.max_health, 4.0)
	_check("it bites a ghoul", ghoul.health.current <= ghoul.health.max_health - _config(trap).prey_damage + 1.0)
	_check("and they do not blame Alex", not ghoul.is_hunting() and others.all(func(m: Monster) -> bool: return not m.is_hunting()))
	var stay := ghoul.global_position
	await _until(func() -> bool:
		if not ghoul.health.is_dead():
			ghoul.global_position = stay # The bites push it away.
		return ghoul.health.is_dead(), 10.0)
	_check("it can kill one", ghoul.health.is_dead())


func _test_animal(trap: Flytrap) -> void:
	var animal := StandIn.new()
	_main.add_child(animal)
	animal.health.setup(60.0)
	animal.global_position = _beside(trap, 2.0)
	await _until(func() -> bool: return animal.health.is_dead(), 8.0)
	_check("it kills an animal", animal.health.is_dead())
	await _wait(roundi(_config(trap).calm_time * 60.0) + 150)
	_check("and leaves a dead one alone", trap.state == Flytrap.State.STILL)
	animal.queue_free()


func _test_shots(trap: Flytrap) -> void:
	await _put(_beside(trap, 14.0))
	# A lucky critical hit would kill it at once.
	_player.gun.config.critical_chance = 0.0
	_input.aim = true
	await _wait(40)
	_look_at(trap.get_node("HeadHurtbox").global_position)
	await _fire()
	_check("a shot hurts it (%.0f of %.0f)" % [trap.health.current, trap.health.max_health], trap.health.current < trap.health.max_health - 40.0)
	_check("and it opens in anger", trap.state == Flytrap.State.WARN)
	var shots := 1
	while not trap.health.is_dead() and shots < 12:
		_look_at((trap.get_node("HeadHurtbox") as Node3D).global_position)
		await _fire()
		shots += 1
	_check("%d shots kill it" % shots, trap.health.is_dead() and shots in range(2, 9))
	_input.aim = false
	await _wait(150)
	_check("it lies on the snow", _top(trap) < 1.6)
	_bites = 0
	await _put(_beside(trap, 1.5))
	await _wait(180)
	_check("and bites nobody any more", _bites == 0)
	await _put(Vector3(3, 0.1, 14))


## Monsters walk straight at each trap from one side to the other.
func _test_ways_past() -> void:
	await _put(Vector3(-2, 3.5, 1)) # Upstairs: nobody sees him.
	_clock.advance(fposmod(21.0 - _clock.hour, 24.0))
	var house: House = _main.get_node("House")
	house.health.setup(1000000.0)
	house.door.setup(1000000.0)
	var map: RID = _ground.get_world_3d().navigation_map
	var walkers := _pack.living()
	for i in walkers.size():
		walkers[i].health.setup(100000.0)
		walkers[i].marches = true
		var trap := _traps[(i + 5) % _traps.size()]
		var spot := trap.position + Vector3(trap.position.x, 0, trap.position.z).normalized() * 5.0
		spot.y = _ground.height_at(spot.x, spot.z)
		walkers[i].rush_from(NavigationServer3D.map_get_closest_point(map, spot))
	var arrived := func() -> int: return walkers.filter(func(m: Monster) -> bool: return m.is_attacking_house()).size()
	await _until(func() -> bool: return arrived.call() == walkers.size(), WALK_TIME)
	var bitten := walkers.filter(func(m: Monster) -> bool: return m.health.current < 99999.0).size()
	for monster in walkers:
		if not monster.is_attacking_house():
			print("      missing: %s at %s, %d m from the house" % [monster.config.display_name, monster.global_position.round(), monster.global_position.length()])
	_check("%d of %d monsters came past the flytraps to the house, %d bitten" % [arrived.call(), walkers.size(), bitten], arrived.call() == walkers.size())


func _config(_trap: Flytrap) -> FlytrapConfig:
	return (_main.get_node("Flytraps") as Flytraps).config


## A spot this far from a trap, on the side away from the villa.
func _beside(trap: Flytrap, gap: float) -> Vector3:
	var out := (_flat(trap.position) - _ground.config.villa_position).normalized() * gap
	var spot := trap.position + Vector3(out.x, 0.0, out.y)
	spot.y = _ground.height_at(spot.x, spot.z) + 0.1
	return spot


## Height of the highest point of the jaws, roughly.
func _top(trap: Flytrap) -> float:
	var skeleton: Skeleton3D = trap.find_child("Skeleton3D", true, false)
	var top := 0.0
	for x: float in [0.0, 0.5, 0.95]:
		var jaw := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("upper"))
		top = maxf(top, (jaw * Vector3(0.0, 0.3 if x == 0.5 else 0.0, x)).y - trap.position.y)
	return top


func _flat(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


func _fire() -> void:
	await _wait(2)
	_input.fire = true
	await _wait(2)
	_input.fire = false
	await _wait(18)


func _look_at(point: Vector3) -> void:
	var gap := (point - _player.eye_position()).normalized()
	_rig.pitch = asin(gap.y)
	_rig.yaw = atan2(-gap.x, -gap.z)


func _put(at: Vector3) -> void:
	_player.position = at
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await _wait(5)


func _until(done: Callable, seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		if done.call():
			return
		await physics_frame


func _wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
