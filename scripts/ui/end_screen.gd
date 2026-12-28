class_name EndScreen
extends CanvasLayer
## Win or lose: what happened, how far Alex came, restart or quit.

const WIN_COLOR := Color(1, 0.84, 0.5)
const LOSE_COLOR := Color(0.9, 0.3, 0.25)

@export var watch: NightWatch

@onready var _title: Label = $Center/Box/Title
@onready var _restart: Button = $Center/Box/Restart


func _ready() -> void:
	hide()
	watch.ended.connect(_show)
	_restart.pressed.connect(restart)
	$Center/Box/Quit.pressed.connect(get_tree().quit)


## Esc must not bring the pause menu up, or carry on with the game.
func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _show(won: bool, reason: String) -> void:
	_title.text = "You survived" if won else "You lost"
	_title.add_theme_color_override("font_color", WIN_COLOR if won else LOSE_COLOR)
	$Center/Box/Reason.text = reason
	$Center/Box/Score.text = "Nights survived: %d of %d\nMonsters killed: %d" % [
		watch.nights_survived(), watch.config.nights_to_win, watch.kills]
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	_restart.grab_focus()
