extends Node
## Keys for trying things out: T skips time, N starts the attack at once,
## M goes on to the next night, L gives a level, K gives 100 coins.
## The setting "Test keys" turns them all on or off.

const COINS := 100

@export var clock: GameClock
@export var watch: NightWatch
@export var player: Player


func _unhandled_input(event: InputEvent) -> void:
	if not Settings.test_keys or watch.is_over:
		return
	if event.is_action_pressed("skip_time"):
		clock.skip_to_next_phase()
	elif event.is_action_pressed("start_attack"):
		watch.start_attack_now()
	elif event.is_action_pressed("next_night"):
		watch.go_to_next_night()
	elif event.is_action_pressed("gain_level"):
		player.progress.add_level()
	elif event.is_action_pressed("gain_coins"):
		player.progress.add_coins(COINS)
