class_name MainMenu
extends Control
## The first screen: Story Mode, Free Roam, Settings and Quit. A new story
## opens with a short text.

const LETTERS := 56
const TITLE_LETTERS := 118
# The menu stands on the left of the picture.
const MENU_SHARE := 0.52

## What the player reads before his first day.
@export_multiline var opening := ""

var _list: VBoxContainer
var _settings: SettingsPanel
var _story: Control
var _note: Label


func _ready() -> void:
	Settings.apply()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	theme = UiKit.theme()
	var column := VBoxContainer.new()
	column.set_anchors_preset(PRESET_LEFT_WIDE)
	column.anchor_right = MENU_SHARE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 26)
	add_child(column)
	var title := CrystalText.new()
	title.letter_size = TITLE_LETTERS
	title.text = "Snowbound"
	column.add_child(title)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	column.add_child(_list)
	_note = UiKit.label(" ", 22, UiKit.DIM)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_note)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(PRESET_FULL_RECT)
	middle.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(middle)
	_settings = SettingsPanel.new()
	_settings.hide()
	_settings.closed.connect(_show_main)
	middle.add_child(_settings)
	_story = _make_story()
	_story.hide()
	middle.add_child(_story)
	_show_main()


## Every line of the menu as it is shown now, for the tests.
func lines() -> Array[CrystalButton]:
	var found: Array[CrystalButton] = []
	found.assign(_list.get_children())
	return found


## Esc goes back from the opening text.
func _unhandled_input(event: InputEvent) -> void:
	if _story.visible and event.is_action_pressed("pause"):
		_show_main()


func _show_main() -> void:
	_settings.hide()
	_story.hide()
	_list.show()
	_clear()
	_add("Story Mode", _choose_story, "Survive seven nights and pass Miss Lucy's exam")
	var free := _add("Free Roam", Game.carry_on.bind(Game.Mode.FREE_ROAM), "The same world, for as long as you like")
	if not Game.profile.passed:
		free.disabled = true
		free.focus_mode = FOCUS_NONE
		free.mouse_entered.connect(_say.bind("Pass the exam to unlock Free Roam"))
	_add("Settings", _show_settings)
	_add("Quit", get_tree().quit)
	_list.get_child(0).grab_focus()


func _choose_story() -> void:
	if not Game.has_save(Game.Mode.STORY):
		_show_story()
		return
	_clear()
	_add("Continue", Game.carry_on.bind(Game.Mode.STORY), "From the last morning")
	_add("New Exam", _show_story, "Your saved exam will be lost once the new one begins")
	_add("Back", _show_main)
	_list.get_child(0).grab_focus()


func _show_story() -> void:
	_list.hide()
	_say(" ")
	_story.show()
	_story.find_child("Begin", true, false).grab_focus()


func _show_settings() -> void:
	_list.hide()
	_settings.show()


func _make_story() -> Control:
	var panel := PanelContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	panel.add_child(box)
	var text := UiKit.label(opening, 25)
	text.custom_minimum_size.x = 860
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_constant_override("line_spacing", 8)
	box.add_child(text)
	var begin := CrystalButton.new()
	begin.name = "Begin"
	begin.words = "Begin"
	begin.pressed.connect(func() -> void:
		begin.words = "Loading"
		await get_tree().process_frame
		await get_tree().process_frame
		Game.start_new(Game.Mode.STORY))
	box.add_child(begin)
	return panel


func _clear() -> void:
	_say(" ")
	UiKit.clear(_list)


func _add(words: String, action: Callable, note := " ") -> CrystalButton:
	var line := CrystalButton.new()
	line.words = words
	line.letter_size = LETTERS
	line.pressed.connect(action)
	line.focus_entered.connect(_say.bind(note))
	_list.add_child(line)
	return line


func _say(text: String) -> void:
	_note.text = text
