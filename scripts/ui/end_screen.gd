class_name EndScreen
extends CanvasLayer
## Alex failed: what happened, and whether he tries this day again. When he
## has passed, it only leads on to Miss Lucy's study.

const LOSE_COLOR := Color(0.9, 0.3, 0.25)

@export var watch: NightWatch

@onready var _title: Label = $Center/Box/Title
@onready var _restart: Button = $Center/Box/Restart


func _ready() -> void:
	hide()
	watch.ended.connect(_show)
	_restart.pressed.connect(Game.try_again)
	$Center/Box/Quit.pressed.connect(Game.to_menu)


## Esc must not bring the pause menu up, or carry on with the game.
func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()


func _show(won: bool, reason: String) -> void:
	if won:
		Game.pass_exam(watch.exam.grade(), watch.world.saved_nodes())
		return
	_title.text = "You lost"
	_title.add_theme_color_override("font_color", LOSE_COLOR)
	$Center/Box/Reason.text = reason
	$Center/Box/Score.text = "Nights survived: %d of %d\nMonsters killed: %d" % [
		watch.nights_survived(), watch.config.nights_to_win, watch.exam.kills]
	if Game.mode == Game.Mode.FREE_ROAM:
		$Center/Box/Score.text = "Nights survived: %d" % watch.nights_survived()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	_restart.grab_focus()
