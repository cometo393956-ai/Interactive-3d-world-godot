class_name CrystalButton
extends Button
## A line of a menu in crystal letters. It lights up under the mouse.

@export var words := "":
	set(value):
		words = value
		if _letters != null:
			_letters.text = words
@export var letter_size := 54

var _letters: CrystalText


func _ready() -> void:
	flat = true
	focus_mode = FOCUS_ALL
	for style: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	_letters = CrystalText.new()
	_letters.letter_size = letter_size
	_letters.text = words
	_letters.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_letters)
	custom_minimum_size = Vector2(_letters.custom_minimum_size.x + 40.0, letter_size * 1.45)
	mouse_entered.connect(grab_focus)


func _process(delta: float) -> void:
	modulate.a = 0.35 if disabled else 1.0
	var goal := 1.0 if (has_focus() or is_hovered()) and not disabled else 0.0
	if not is_equal_approx(_letters.lit, goal):
		_letters.lit = move_toward(_letters.lit, goal, delta * 6.0)
	_letters.scale = Vector2.ONE * (1.0 + 0.05 * _letters.lit)
	_letters.pivot_offset = _letters.size * 0.5
