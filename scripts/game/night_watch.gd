class_name NightWatch
extends Node
## The rules of the seven nights: when an attack is over, when Alex may
## sleep, the morning repairs, and how the game is won or lost.

## Something to tell the player in large letters.
signal announced(text: String)
signal slept
## The game is over. The world should stop now.
signal ended(won: bool, reason: String)

@export var config: NightConfig
@export var clock: GameClock
@export var pack: VillaMonsters
@export var house: House
@export var player: Player
@export var exam: Exam
@export var world: World
@export var task: DailyTask

var is_over := false
## Tonight's attackers are dead and nobody hunts Alex.
var is_cleared := false


func _ready() -> void:
	clock.phase_changed.connect(_on_phase_changed)
	player.died.connect(func() -> void: _end(false, "You have collapsed." if player.hunger.is_empty() else "Alex has fallen."))
	pack.boss_came.connect(func(boss: Monster) -> void: announced.emit("The %s is coming!" % boss.config.display_name))
	house.destroyed.connect(func() -> void: _end(false, "The house is destroyed."))
	house.door.broken.connect(func() -> void: announced.emit("The front door is broken!"))
	house.bed.used.connect(sleep)


func _physics_process(_delta: float) -> void:
	var was_cleared := is_cleared
	is_cleared = clock.is_night() and pack.is_ready and pack.attackers().is_empty() \
			and not pack.living().any(func(monster: Monster) -> bool: return monster.is_hunting())
	if is_cleared and not was_cleared and not is_over:
		announced.emit("The attack is over. Sleep in your bed upstairs.")
	_show_bed()


func can_sleep() -> bool:
	return is_cleared and not is_over


func sleep() -> void:
	if not can_sleep():
		return
	player.health.heal(player.health.max_health)
	player.hunger.sleep()
	slept.emit()
	clock.sleep_until_morning()


## For testing: night falls now, with the attackers close to the house. Once
## the attack is over, it goes on to the next night.
func start_attack_now() -> void:
	if is_over:
		return
	if not pack.is_ready:
		announced.emit("The monsters are still loading. Press N again in a moment.")
		return
	if not clock.is_night() or pack.attackers().is_empty():
		clock.skip_to_next_phase()
		while not clock.is_night() and not is_over:
			clock.skip_to_next_phase()
	if not is_over:
		pack.rush_house(config.attack_key_distance)


## For testing: on to nightfall, of the next day if it is night already.
func go_to_next_night() -> void:
	if is_over or not pack.is_ready:
		return
	clock.skip_to_next_phase()
	while not clock.is_night() and not is_over:
		clock.skip_to_next_phase()


## One line about the night, or nothing by day.
func status_text() -> String:
	match clock.phase:
		GameClock.Phase.EVENING:
			return "%s is close. Go home and shut the door" % night_name()
		GameClock.Phase.NIGHT when is_cleared:
			return "The attack is over. Sleep upstairs until morning"
		GameClock.Phase.NIGHT:
			return "%s      Attackers left: %d" % [night_name(), pack.attackers().size()]
	return ""


func night_name() -> String:
	return "Night %d of %d" % [clock.day, config.nights_to_win] if Game.mode == Game.Mode.STORY else "Night %d" % clock.day


func nights_survived() -> int:
	return clock.day - 1


func _on_phase_changed(phase: GameClock.Phase) -> void:
	if is_over:
		return
	if phase == GameClock.Phase.NIGHT:
		var count := pack.attackers().size()
		if count > 0:
			announced.emit("Night %d. %d attackers are coming!" % [clock.day, count])
	elif phase == GameClock.Phase.DAY:
		task.end_day()
		exam.note_dawn()
		if clock.day > config.nights_to_win and Game.mode == Game.Mode.STORY:
			_end(true, "You held the house for %d nights." % config.nights_to_win)
		else:
			house.mend()
			task.start_day(clock.day)
			announced.emit("Day %d. The door is mended and the house repaired." % clock.day)
			world.keep_morning.call_deferred()


func _show_bed() -> void:
	house.bed.is_usable = can_sleep()
	if can_sleep():
		house.bed.prompt = "Sleep until 06:00"
	elif clock.is_night():
		house.bed.prompt = "You cannot sleep while monsters attack"
	else:
		house.bed.prompt = "You can sleep at night, once the attack is over"


func _end(won: bool, reason: String) -> void:
	if is_over:
		return
	is_over = true
	if not won:
		Game.note_death()
	await get_tree().create_timer(config.end_delay, false, true).timeout
	ended.emit(won, reason)
