extends CanvasLayer
## Esc pauses and frees the mouse. Also handles fullscreen.


func _ready() -> void:
	$Center/Box/Resume.pressed.connect(_set_paused.bind(false))
	$Center/Box/Quit.pressed.connect(get_tree().quit)
	_set_paused(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_set_paused(not get_tree().paused)
	elif event.is_action_pressed("toggle_fullscreen"):
		var window := get_window()
		var full := window.mode == Window.MODE_FULLSCREEN
		window.mode = Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN
		if full:
			window.size = Vector2i(1280, 720)
			window.move_to_center()


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	visible = paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
