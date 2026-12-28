class_name BagScreen
extends Screen
## Alex's bag, opened with Tab: what he carries, and buttons to eat or drink.

@export var player: Player

var _said := ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("open_bag") and not is_open and not player.is_dead():
		_said = ""
		open()
		get_viewport().set_input_as_handled()


func _fill() -> void:
	super()
	_add_title("Bag")
	var progress := player.progress
	var bag := player.bag
	var next := "highest level" if progress.xp_needed() == 0 else "%d of %d XP" % [progress.xp, progress.xp_needed()]
	_box.add_child(UiKit.label("Level %d  (%s)      %d coins      %d crystals      Armour: %s" % [
			progress.level, next, progress.coins, bag.crystals, "yes" if bag.has_armour else "none"], 22, UiKit.GOLD))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 10)
	_box.add_child(grid)
	var is_empty := true
	for item in bag.catalog.items:
		if bag.count(item.id) > 0:
			grid.add_child(_line(item))
			is_empty = false
	if is_empty:
		_box.add_child(UiKit.label("Nothing to eat or use. Elira's shop is open by day.", 20, UiKit.DIM))
	_box.add_child(UiKit.label("Hunger: %d%% full" % roundi(player.hunger.fullness * 100.0), 20, UiKit.DIM))
	if _said != "":
		_box.add_child(UiKit.label(_said, 20, UiKit.ICE))
	_add_close("Close")


func _line(item: ItemConfig) -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	line.add_child(UiKit.icon(item.icon))
	var words := VBoxContainer.new()
	words.custom_minimum_size.x = 330
	words.add_child(UiKit.label("%s  x%d" % [item.title, player.bag.count(item.id)]))
	words.add_child(UiKit.label(item.note, 17, UiKit.DIM))
	line.add_child(words)
	if item.is_usable():
		var use := UiKit.button("Eat" if item.kind == ItemConfig.Kind.FOOD else "Drink", _use.bind(item), 90)
		var reason := player.bag.reason_not_to_use(item)
		use.disabled = reason != ""
		use.tooltip_text = reason
		line.add_child(use)
	return line


func _use(item: ItemConfig) -> void:
	if player.bag.use(item.id):
		_said = "%s: %s" % [item.title, item.note]
	_fill()
