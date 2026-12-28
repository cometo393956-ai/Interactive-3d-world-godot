class_name SettingsPanel
extends PanelContainer
## The settings, shown in the main menu and while the game is paused.

signal closed


func _ready() -> void:
	theme = UiKit.theme()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	var title := CrystalText.new()
	title.letter_size = 44
	title.text = "Settings"
	box.add_child(title)
	var rows := GridContainer.new()
	rows.columns = 2
	rows.add_theme_constant_override("h_separation", 40)
	rows.add_theme_constant_override("v_separation", 16)
	box.add_child(rows)
	_add_choice(rows, "Graphics", Graphics.levels.map(func(level: GraphicsConfig) -> String: return level.title), Settings.graphics,
			func(index: int) -> void: Settings.graphics = index)
	_add_slider(rows, "Sound", 0.0, 1.0, Settings.sound, func(share: float) -> void: Settings.sound = share)
	_add_slider(rows, "Music", 0.0, 1.0, Settings.music, func(share: float) -> void: Settings.music = share)
	_add_slider(rows, "Mouse speed", 0.2, 3.0, Settings.mouse, func(share: float) -> void: Settings.mouse = share)
	_add_switch(rows, "Fullscreen", Settings.fullscreen, func(is_on: bool) -> void: Settings.fullscreen = is_on)
	_add_switch(rows, "Hints", Settings.hints, func(is_on: bool) -> void: Settings.hints = is_on)
	_add_switch(rows, "Test keys (T, N, M, L, K)", Settings.test_keys, func(is_on: bool) -> void: Settings.test_keys = is_on)
	var back := UiKit.button("Back", close, 220)
	back.size_flags_horizontal = SIZE_SHRINK_CENTER
	box.add_child(back)


func close() -> void:
	closed.emit()


func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()


func _add_slider(rows: Control, title: String, least: float, most: float, value: float, use: Callable) -> void:
	rows.add_child(UiKit.label(title))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(320, 30)
	slider.size_flags_vertical = SIZE_SHRINK_CENTER
	slider.min_value = least
	slider.max_value = most
	slider.step = 0.05
	slider.value = value
	var number := UiKit.label("%d%%" % roundi(value * 100.0), 20, UiKit.DIM)
	number.custom_minimum_size.x = 64
	slider.value_changed.connect(func(now: float) -> void:
		number.text = "%d%%" % roundi(now * 100.0)
		use.call(now)
		Settings.keep())
	line.add_child(slider)
	line.add_child(number)
	rows.add_child(line)


## One button for each choice, side by side.
func _add_choice(rows: Control, title: String, names: Array, chosen: int, use: Callable) -> void:
	rows.add_child(UiKit.label(title))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for i in names.size():
		var button := UiKit.button(names[i], func() -> void:
			use.call(i)
			Settings.keep(), 96)
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = i == chosen
		line.add_child(button)
	rows.add_child(line)


func _add_switch(rows: Control, title: String, value: bool, use: Callable) -> void:
	rows.add_child(UiKit.label(title))
	var switch := CheckButton.new()
	switch.button_pressed = value
	switch.size_flags_horizontal = SIZE_SHRINK_BEGIN
	switch.toggled.connect(func(is_on: bool) -> void:
		use.call(is_on)
		Settings.keep())
	rows.add_child(switch)
