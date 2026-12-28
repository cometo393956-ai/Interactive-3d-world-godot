class_name Gains
extends VBoxContainer
## Short lines at the side: XP, coins and things Alex just got.

const STAY := 3.0
const FADE := 0.6
const MOST := 6

var _coins_line: Label
var _coins := 0
var _xp_line: Label
var _xp := 0


func setup(player: Player) -> void:
	player.progress.xp_gained.connect(_on_xp)
	player.progress.coins_changed.connect(_on_coins)
	player.bag.item_gained.connect(_on_item)


func say(text: String, color := UiKit.TEXT) -> Label:
	if get_child_count() >= MOST:
		var oldest := get_child(0)
		remove_child(oldest)
		oldest.queue_free()
	var line := UiKit.label(text, 24, color)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	line.add_theme_constant_override("outline_size", 7)
	add_child(line)
	var fade := line.create_tween()
	fade.tween_interval(STAY)
	fade.tween_property(line, "modulate:a", 0.0, FADE)
	fade.tween_callback(line.queue_free)
	return line


## Gains that follow close on each other are added up in one line.
func _on_xp(amount: int) -> void:
	_xp = amount + (_xp if _is_fresh(_xp_line) else 0)
	if _is_fresh(_xp_line):
		_xp_line.free()
	_xp_line = say("+%d XP" % _xp, UiKit.ICE)


func _on_coins(_total: int, change: int) -> void:
	if change == 0:
		return
	var goes_on := _is_fresh(_coins_line) and signi(change) == signi(_coins)
	_coins = change + (_coins if goes_on else 0)
	if goes_on:
		_coins_line.free()
	_coins_line = say("%+d coins" % _coins, UiKit.GOLD)


func _on_item(item: ItemConfig, count: int) -> void:
	say("%s x%d" % [item.title, count] if count > 1 else item.title)


## line: may be gone already, so it has no type here.
func _is_fresh(line: Variant) -> bool:
	return is_instance_valid(line) and line.modulate.a > 0.9
