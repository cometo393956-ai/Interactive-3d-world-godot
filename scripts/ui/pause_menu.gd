extends CanvasLayer
## Esc pauses and frees the mouse. Also handles fullscreen.

var _settings: SettingsPanel

@onready var _box: VBoxContainer = $Center/Box


func _ready() -> void:
	$Center/Box/Resume.pressed.connect(_set_paused.bind(false))
	$Center/Box/Settings.pressed.connect(_show_settings.bind(true))
	$Center/Box/Quit.pressed.connect(Game.to_menu)
	_settings = SettingsPanel.new()
	_settings.hide()
	_settings.closed.connect(_show_settings.bind(false))
	$Center.add_child(_settings)
	_set_paused(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_set_paused(not get_tree().paused)
	elif event.is_action_pressed("toggle_fullscreen"):
		Settings.fullscreen = not Settings.fullscreen
		Settings.keep()


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	visible = paused
	_show_settings(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED


func _show_settings(shown: bool) -> void:
	_settings.visible = shown
	_box.visible = not shown
	if visible and not shown:
		$Center/Box/Resume.grab_focus()
