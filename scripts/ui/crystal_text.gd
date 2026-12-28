class_name CrystalText
extends Control
## A word in glowing blue crystal letters, for titles and menus.

const FONT: Font = preload("res://assets/fonts/cinzel_bold.woff2")
const LOOK: Shader = preload("res://assets/shaders/crystal_text.gdshader")
const OUTLINE := Color(0, 0, 0)
# Size of the glow compared with the letters, and how strong it is.
const GLOW: Dictionary[float, float] = {0.42: 0.07, 0.28: 0.12, 0.15: 0.24, 0.05: 0.8}

@export var text := "":
	set(value):
		text = value
		_show()
@export var letter_size := 64:
	set(value):
		letter_size = value
		_show()

## 0 as usual, 1 lit up by the mouse.
var lit := 0.0:
	set(value):
		lit = value
		for look in _looks:
			look.set_shader_parameter("shine", 1.0 + 2.0 * lit)
			look.set_shader_parameter("halo", Color(0.12, 0.5, 1.0).lerp(Color(0.45, 0.85, 1.0), lit))

var _looks: Array[ShaderMaterial] = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_show()


func _show() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		child.queue_free()
	_looks.clear()
	for share in GLOW:
		_add_layer(roundi(letter_size * share), GLOW[share], false)
	_add_layer(0, 1.0, true)
	custom_minimum_size = FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, letter_size) + Vector2(letter_size * 0.4, 0)


func _add_layer(outline: int, strength: float, is_letter: bool) -> void:
	var label := Label.new()
	label.text = text
	label.set_anchors_preset(PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", letter_size)
	label.add_theme_color_override("font_color", Color.WHITE if is_letter else Color(1, 1, 1, 0))
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.add_theme_constant_override("outline_size", outline * 2)
	label.modulate.a = strength
	label.mouse_filter = MOUSE_FILTER_IGNORE
	var look := ShaderMaterial.new()
	look.shader = LOOK
	look.set_shader_parameter("facet", letter_size * 0.27)
	label.material = look
	_looks.append(look)
	add_child(label)
