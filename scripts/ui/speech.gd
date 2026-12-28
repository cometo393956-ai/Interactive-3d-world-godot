class_name Speech
extends PanelContainer
## What somebody says, at the bottom of the screen. Longer lines stay longer,
## and one follows after the other.

const FADE := 0.35
const SHORTEST := 3.0
const PER_LETTER := 0.05
const WIDTH := 860

var _waiting: Array[Array] = []
var _left := 0.0
var _name: Label
var _text: Label


func _ready() -> void:
	theme = UiKit.theme()
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size.x = WIDTH
	var column := VBoxContainer.new()
	add_child(column)
	_name = UiKit.label("", 19, UiKit.GOLD)
	column.add_child(_name)
	_text = UiKit.label("", 23)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_text)
	modulate.a = 0.0


func say(who: String, text: String) -> void:
	for line in _waiting:
		if line[1] == text:
			return
	_waiting.append([who, text])


func is_talking() -> bool:
	return _left > 0.0 or not _waiting.is_empty()


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 and not _waiting.is_empty():
		var line: Array = _waiting.pop_front()
		_name.text = line[0]
		_text.text = line[1]
		_left = maxf(SHORTEST, _text.text.length() * PER_LETTER) + FADE
	# The height of wrapped text is only known a moment after it is set.
	if size.y > get_combined_minimum_size().y:
		reset_size()
	modulate.a = move_toward(modulate.a, 1.0 if _left > FADE else 0.0, delta / FADE)
