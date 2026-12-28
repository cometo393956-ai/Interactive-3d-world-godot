extends SceneTree
## Plays the game from the first morning until the exam is passed or lost,
## with the bot of play_bot.gd. It prints a line for each day and night, which
## is what the numbers in the config files were balanced with.
## Run: godot --headless --fixed-fps 60 --script res://tests/play_test.gd -- [skill] [life] [nights] [seed]
##   skill   poor, normal or good
##   life    home (only shops by day) or explorer (one cave or the villa each day)
##   nights  how many to play, 7 by default
## Without arguments it plays the first two nights, as a quick check.

const BALCONY := Vector3(0, 3.5, 6.4)
const YARD := Vector3(0, 0.3, 13.0)
const PLACES: Array[int] = [0, 1, 2, 3, 5, 4, 5]
# Something is wrong when a cave takes longer than this many seconds.
const DEN_TIME := 420.0

var _main: Node
var _clock: GameClock
var _player: Player
var _house: House
var _pack: VillaMonsters
var _watch: NightWatch
var _dens: Dens
var _exam: Exam
var _bot: PlayBot
var _ended := ""
var _won := false
var _hurt := 0.0
var _lowest := 1.0
var _used := 0
var _crystals := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var words := OS.get_cmdline_user_args()
	var skill := words[0] if words.size() > 0 else "good"
	var life := words[1] if words.size() > 1 else "home"
	var nights := int(words[2]) if words.size() > 2 else 2
	seed(int(words[3]) if words.size() > 3 else 4)
	Game.use_folder("user://test_play_%d/" % OS.get_process_id())
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	current_scene = _main
	_clock = _main.get_node("Clock")
	_player = _main.get_node("Player")
	_house = _main.get_node("House")
	_pack = _main.get_node("VillaMonsters")
	_watch = _main.get_node("NightWatch")
	_dens = _main.get_node("Dens")
	_exam = _main.get_node("Exam")
	_make_bot(skill)
	while not _pack.is_ready:
		await physics_frame
	# The end screens are not part of this.
	for end in _watch.ended.get_connections():
		if end.callable.get_object() is EndScreen:
			_watch.ended.disconnect(end.callable)
	_watch.ended.connect(func(won: bool, reason: String) -> void:
		_won = won
		_ended = reason)
	_player.was_hit.connect(func(_hit: Hit) -> void: _lowest = minf(_lowest, _player.health.current / _player.health.max_health))
	_player.health.damaged.connect(func(hit: Hit) -> void: _hurt += hit.damage)
	print("%s player, %s" % [skill, life])
	var survived := 0
	for night in range(1, nights + 1):
		await _day(life)
		if _ended != "":
			break
		await _night()
		if _ended != "":
			break
		survived = night
	if nights == 7:
		_check(_won, "the exam is passed (%s)" % _ended)
		print("grade: ", _exam.grade())
	else:
		_check(survived == nights, "%d nights survived %s" % [survived, _ended])
	Game.forget_folder()
	print("RESULT: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


func _make_bot(skill: String) -> void:
	_bot = PlayBot.new()
	_bot.skill = PlayBot.SKILLS[skill]
	_bot.player = _player
	_bot.pack = _pack
	_bot.dens = _dens
	_bot.house = _house
	_player.input.queue_free()
	_player.add_child(_bot)
	_player.input = _bot


func _day(life: String) -> void:
	_begin()
	var from := _state()
	if life == "explorer":
		await _shop()
		await _explore(_dens.config.places[PLACES[(_clock.day - 1) % PLACES.size()]])
		if _ended != "" or _player.is_dead():
			return
		_report("day %d   %-16s" % [_clock.day, _dens.config.places[PLACES[(_clock.day - 1) % PLACES.size()]].title], from)
	await _shop()


## Everything a careful player would buy, through the shop's own window.
func _shop() -> void:
	var screen: ShopScreen = _main.get_node("ShopScreen")
	screen.open()
	var bag := _player.bag
	for i in 60:
		await _wait(2)
		var coins := _player.progress.coins
		if bag.crystals < 70 + 25 * mini(_clock.day, 5) and coins >= 10:
			screen._buy_item(bag.catalog.find(&"crystals"))
		elif bag.count(&"potion") < 1 + _clock.day / 3 and coins >= 25:
			screen._buy_item(bag.catalog.find(&"potion"))
		elif bag.count(&"fruit") < 1 and coins >= 15:
			screen._buy_item(bag.catalog.find(&"fruit"))
		elif not _buy_next(screen):
			break
	screen.close()


## The next large thing. False when he has to save for it.
func _buy_next(screen: ShopScreen) -> bool:
	var bag := _player.bag
	var coins := _player.progress.coins
	var guns := screen.config.guns
	if not bag.has_gun(guns[1]):
		if coins < guns[1].price:
			return false
		screen._buy_gun(guns[1])
		return true
	if not bag.has_armour:
		if coins < 120:
			return false
		screen._buy_item(bag.catalog.find(&"armour"))
		return true
	for gun: GunConfig in [guns[2], guns[3]]:
		if not bag.has_gun(gun):
			if coins < gun.price:
				return false
			screen._buy_gun(gun)
			return true
	for gun in bag.owned_guns():
		var done := bag.upgrades_of(gun)
		if done < 2 and gun.price > 0 or gun.id == &"ember_rifle" and done < 2:
			if coins < screen.config.upgrade_prices[done]:
				return false
			screen._upgrade(gun, screen.config.upgrade_prices[done])
			return true
	return false


## Clears a cave or the villa, takes all there is and comes out again.
func _explore(place: DenConfig) -> void:
	_dens.enter(place)
	await _until(func() -> bool: return _dens.den != null and not _dens._is_moving, 5.0)
	var left := DEN_TIME
	while _dens.den != null and left > 0.0 and not _player.is_dead():
		left -= 0.2
		await _wait(12)
		if _dens.den == null:
			break
		var page: Screen = _main.get_node("PageScreen")
		if page.is_open:
			page.close()
		if _player.health.current < _player.health.max_health * 0.3 and _player.bag.count(&"potion") == 0:
			_dens.leave() # Better poor than dead.
			break
		var next := _next_in_den()
		if next == null:
			break
		_bot.goal = next.global_position
		if next is Interactable and (next as Interactable).distance_from(_player.global_position) < INF:
			_bot.queue_interact()
	_bot.goal = Vector3.INF
	if left <= 0.0:
		var thing := _next_in_den()
		_check(false, "%s: he got stuck at %s, looking for %s at %s, target %s, %s" % [place.title, _player.global_position - Dens.PLACE,
				thing.get_parent().name, thing.global_position - Dens.PLACE, _player.interactor.target, _bot._target])
	if _player.is_dead():
		await _until(func() -> bool: return _ended != "", 10.0)
		return
	if _dens.den != null:
		_player.global_position = _dens.den.way_out.global_position
		await _wait(10)
		_dens.leave()
	await _until(func() -> bool: return _dens.den == null and not _dens._is_moving, 5.0)
	_check(_dens.den == null, "%s: he comes out again (%.0f s)" % [place.title, DEN_TIME - left])


## The closest guard, then the closest thing to take. Null when all is done.
func _next_in_den() -> Node3D:
	var best: Node3D = null
	var best_gap := INF
	for guard in _dens.den.guards:
		var gap := guard.global_position.distance_to(_player.global_position)
		if gap < best_gap:
			best = guard
			best_gap = gap
	var hall := _dens.den as VillaHall
	if best == null and hall != null and hall.portal != null and not hall.portal.health.is_dead():
		return hall.portal
	if best != null:
		return best
	for thing: Interactable in _dens.den.find_children("*", "Interactable", true, false):
		var gap := thing.global_position.distance_to(_player.global_position)
		if thing != _dens.den.way_out and thing.prompt != "" and gap < best_gap:
			best = thing
			best_gap = gap
	return best


func _night() -> void:
	_player.global_position = _house.global_position + BALCONY
	_player.velocity = Vector3.ZERO
	while not _clock.is_night():
		_clock.skip_to_next_phase()
	await _wait(5)
	_begin()
	var from := _state()
	var came := _pack.attackers().size()
	var bats := 0
	var is_down := false
	var seconds := 0.0
	while _clock.is_night() and not _watch.is_cleared and _ended == "":
		await _wait(30)
		seconds += 0.5
		if not is_down and _bot.idle_time > 12.0 and _is_somebody_near():
			# They are behind the house, so he goes down to them.
			is_down = true
			_player.global_position = _house.global_position + YARD
			_bot.post = _house.global_position + YARD
			await _wait(5)
		if is_down and _bot.idle_time > 3.0:
			var closest := _closest()
			_bot.goal = closest.global_position if closest != null and closest.global_position.distance_to(_house.global_position) < 45.0 else Vector3.INF
		else:
			_bot.goal = Vector3.INF
	_bot.post = Vector3.INF
	_bot.goal = Vector3.INF
	_report("night %d  %2d came %4.0f s" % [_clock.day, came, seconds], from)
	if _ended != "":
		print("   ENDED: ", _ended)
		return
	bats = _pack.living().filter(func(monster: Monster) -> bool: return monster.is_hunting()).size()
	if not _clock.is_night():
		_check(false, "night %d was over in time, %d left" % [_clock.day - 1, bats])
		return
	var day := _clock.day
	_player.global_position = _house.bed.global_position
	await _until(func() -> bool: return _watch.can_sleep() and _player.interactor.target == _house.bed, 6.0)
	_bot.queue_interact()
	await _until(func() -> bool: return _clock.day > day, 3.0)
	_check(_clock.day == day + 1, "he sleeps until day %d" % (day + 1))
	await _until(func() -> bool: return _ended != "", 4.0 if _clock.day > 7 else 0.1)


func _is_somebody_near() -> bool:
	var closest := _closest()
	return closest != null and closest.global_position.distance_to(_house.global_position) < 30.0


func _closest() -> Monster:
	var best: Monster = null
	for monster in _pack.living():
		if (monster.marches or monster.is_hunting()) and (best == null
				or monster.global_position.distance_to(_player.global_position) < best.global_position.distance_to(_player.global_position)):
			best = monster
	return best


func _begin() -> void:
	_hurt = 0.0
	_lowest = 1.0
	_bot.potions = 0


func _state() -> Dictionary:
	return {"shots": _exam.shots, "hits": _exam.hits, "coins": _player.progress.coins, "crystals": _player.bag.crystals, "house": _house.health.current}


func _report(title: String, from: Dictionary) -> void:
	var shots: int = _exam.shots - int(from.shots)
	print("%s | shots %3d hit %2d%% | crystals -%3d left %3d | hurt %4d lowest %3d%% potions %d | house -%4d left %4d door %3d | level %d coins +%d = %d | guns %s" % [
			title, shots, roundi(100.0 * (_exam.hits - int(from.hits)) / maxi(shots, 1)), int(from.crystals) - _player.bag.crystals, _player.bag.crystals,
			roundi(_hurt), roundi(_lowest * 100.0), _bot.potions, roundi(float(from.house) - _house.health.current), roundi(_house.health.current),
			roundi(_house.door.health.current), _player.progress.level, _player.progress.coins - int(from.coins), _player.progress.coins,
			_player.bag.owned_guns().map(func(gun: GunConfig) -> String: return gun.display_name.left(1) + str(_player.bag.upgrades_of(gun)))])


func _until(is_so: Callable, seconds: float) -> bool:
	for i in int(seconds * 60.0):
		if is_so.call():
			return true
		await physics_frame
	return is_so.call()


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _check(passed: bool, text: String) -> void:
	print(("PASS " if passed else "FAIL ") + text)
	if not passed:
		_failures += 1
