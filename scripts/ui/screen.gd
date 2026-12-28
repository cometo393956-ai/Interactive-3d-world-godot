class_name Screen
extends CanvasLayer
## A window over the game, such as the bag or the shop. The game stands
## still while it is open.

var is_open := false

var _box: VBoxContainer


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	layer = 5
	hide()
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.04, 0.09, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var middle := CenterContainer.new()
	middle.theme = UiKit.theme()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var panel := PanelContainer.new()
	middle.add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 14)
	panel.add_child(_box)


func open() -> void:
	if is_open or get_tree().paused:
		return
	is_open = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	_fill()
	Sounds.play("ui/open")


func close() -> void:
	if not is_open:
		return
	is_open = false
	hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if is_open and (event.is_action_pressed("pause") or event.is_action_pressed("open_bag")):
		close()
		get_viewport().set_input_as_handled()


## Override: put the content in _box again.
func _fill() -> void:
	UiKit.clear(_box)


func _add_title(text: String) -> void:
	var title := CrystalText.new()
	title.letter_size = 44
	title.text = text
	_box.add_child(title)


func _add_close(text: String) -> void:
	var closer := UiKit.button(text, close, 220)
	closer.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_box.add_child(closer)
	if closer.is_inside_tree():
		closer.grab_focus.call_deferred()
