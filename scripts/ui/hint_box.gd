class_name HintBox
extends PanelContainer
## A short note at the left side of the screen about something new.

const FADE := 0.35
const WIDTH := 400

var _left := 0.0
var _title: Label
var _text: Label


func _ready() -> void:
	theme = UiKit.theme()
	mouse_filter = MOUSE_FILTER_IGNORE
	var style := UiKit.box(Color(0.04, 0.09, 0.17, 0.88), Color(UiKit.GOLD, 0.55), 18)
	style.border_width_left = 5
	add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	add_child(column)
	_title = UiKit.label("", 23, UiKit.GOLD)
	column.add_child(_title)
	_text = UiKit.label("", 19)
	_text.custom_minimum_size.x = WIDTH
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_text)
	modulate.a = 0.0


func say(title: String, text: String, seconds: float) -> void:
	_title.text = title
	_text.text = text
	_left = seconds
	Sounds.play("ui/hint")


func _process(delta: float) -> void:
	_left -= delta
	if size.y > get_combined_minimum_size().y:
		reset_size()
	modulate.a = move_toward(modulate.a, 1.0 if _left > FADE else 0.0, delta / FADE)
