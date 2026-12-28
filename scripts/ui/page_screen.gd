class_name PageScreen
extends Screen
## Shows a lost page to read.

const WIDTH := 760.0
const INK_COLOR := Color(0.16, 0.10, 0.07)

@export var dens: Dens

var _number := 0


func _ready() -> void:
	super()
	dens.page_found.connect(show_page)


func show_page(number: int) -> void:
	_number = number
	open()


func _fill() -> void:
	super()
	var config := dens.config
	_add_title("Lost page %d of %d" % [_number + 1, config.page_texts.size()])
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", UiKit.box(Color(0.86, 0.79, 0.64), Color(0.5, 0.38, 0.22), 34))
	paper.custom_minimum_size.x = WIDTH
	_box.add_child(paper)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	paper.add_child(column)
	column.add_child(UiKit.label(config.page_titles[_number], 26, INK_COLOR))
	var text := UiKit.label(config.page_texts[_number], 21, INK_COLOR)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(text)
	var count := UiKit.label("Found: %d of %d.   Each page adds a point to your grade." % [dens.pages().size(), config.page_texts.size()], 19, UiKit.GOLD)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(count)
	_add_close("Close")
