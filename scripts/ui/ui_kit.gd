class_name UiKit
extends RefCounted
## The common look of panels, buttons, bars and plain text.

const ICE := Color(0.62, 0.86, 1.0)
const INK := Color(0.035, 0.06, 0.12, 0.93)
const GOLD := Color(1.0, 0.82, 0.42)
const TEXT := Color(0.9, 0.95, 1.0)
const DIM := Color(0.62, 0.72, 0.85)
const BAD := Color(1.0, 0.5, 0.42)

static var _theme: Theme


## For the root control of a screen.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font_size = 22
	_theme.set_stylebox("panel", "PanelContainer", box(INK, Color(ICE, 0.35), 24))
	_theme.set_color("font_color", "Label", TEXT)
	var colors := {"normal": Color(0.09, 0.16, 0.29, 0.95), "hover": Color(0.15, 0.29, 0.5, 0.98),
			"pressed": Color(0.2, 0.42, 0.68), "disabled": Color(0.07, 0.1, 0.16, 0.7), "focus": Color(0, 0, 0, 0)}
	for style: String in colors:
		var edge := Color(ICE, 0.9 if style in ["hover", "focus"] else 0.25)
		_theme.set_stylebox(style, "Button", box(colors[style], edge, 12))
	_theme.set_color("font_color", "Button", TEXT)
	_theme.set_color("font_disabled_color", "Button", Color(DIM, 0.6))
	for style: String in ["scroll", "scroll_focus"]:
		_theme.set_stylebox(style, "VScrollBar", box(Color(1, 1, 1, 0.05), Color(0, 0, 0, 0), 4))
	_theme.set_stylebox("slider", "HSlider", box(Color(0.12, 0.2, 0.34), Color(ICE, 0.3), 4))
	_theme.set_stylebox("grabber_area", "HSlider", box(Color(0.25, 0.55, 0.9), Color(0, 0, 0, 0), 4))
	_theme.set_stylebox("grabber_area_highlight", "HSlider", box(Color(0.35, 0.7, 1.0), Color(0, 0, 0, 0), 4))
	return _theme


static func box(fill: Color, edge: Color, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1 if edge.a > 0.0 else 0)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(margin)
	return style


static func label(text: String, size := 22, color := TEXT) -> Label:
	var made := Label.new()
	made.text = text
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", color)
	return made


static func button(text: String, on_press: Callable, width := 0.0) -> Button:
	var made := Button.new()
	made.text = text
	made.custom_minimum_size.x = width
	made.pressed.connect(on_press)
	return made


## A picture of an item, or an empty space where there is none.
static func icon(picture: Texture2D, size := 56.0) -> TextureRect:
	var made := TextureRect.new()
	made.texture = picture
	made.custom_minimum_size = Vector2(size, size)
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return made


static func clear(holder: Node) -> void:
	for child in holder.get_children():
		holder.remove_child(child)
		child.queue_free()
