class_name DawnReport
extends PanelContainer
## Every morning: what happened since the last one. It goes away by itself.

const STAY := 16.0
const FADE := 1.0

var _left := 0.0
var _box: VBoxContainer


func _ready() -> void:
	theme = UiKit.theme()
	mouse_filter = MOUSE_FILTER_IGNORE
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 6)
	add_child(_box)
	hide()


func show_day(day: int, report: Dictionary) -> void:
	UiKit.clear(_box)
	var title := CrystalText.new()
	title.letter_size = 34
	title.text = "Dawn of Day %d" % day
	_box.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 46)
	_box.add_child(grid)
	var shots: int = report.shots
	var lines := {"Monsters killed": str(report.kills),
		"Accuracy": "%d%%" % roundi(100.0 * report.hits / shots) if shots > 0 else "no shots",
		"Headshots": str(report.headshots), "Damage to the house": str(roundi(report.house_damage)),
		"Coins earned": str(report.coins)}
	for name: String in lines:
		grid.add_child(UiKit.label(name, 21, UiKit.DIM))
		var value := UiKit.label(lines[name], 21)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(value)
	_left = STAY
	reset_size()
	show()


func _process(delta: float) -> void:
	_left -= delta
	modulate.a = clampf(_left / FADE, 0.0, 1.0)
	visible = _left > 0.0
