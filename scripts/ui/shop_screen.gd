class_name ShopScreen
extends Screen
## Elira's shop: what Alex can buy, and what she buys from him.

signal bought(title: String)
signal refused

const FLASH_TIME := 0.5

@export var player: Player
@export var config: ShopConfig

var _said := ""
var _coins: Label
# What he had when it was last drawn, or -1.
var _seen_coins := -1


func open() -> void:
	_said = config.greetings.pick_random()
	_seen_coins = -1
	super()


func _fill() -> void:
	super()
	_add_title("Elira's Shop")
	var words := UiKit.label(_said, 21, UiKit.ICE)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(words)
	_coins = UiKit.label("You have %d coins and %d crystals" % [player.progress.coins, player.bag.crystals], 22, UiKit.GOLD)
	_coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(_coins)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 34)
	_box.add_child(columns)
	var left := _column(columns, "Food and supplies")
	var right := _column(columns, "Guns")
	for item in player.bag.catalog.items:
		if item.price > 0 and item.kind != ItemConfig.Kind.TRAP:
			_offer_item(left, item)
	for gun in config.guns:
		_offer_gun(right, gun)
	right.add_child(UiKit.label("Traps", 24, UiKit.DIM))
	for item in player.bag.catalog.items:
		if item.kind == ItemConfig.Kind.TRAP:
			_offer_item(right, item)
	_offer_loot(right)
	_add_close("Leave")
	if player.progress.coins != _seen_coins and _seen_coins >= 0:
		_coins.modulate = Color(2.2, 2.2, 2.2)
		create_tween().tween_property(_coins, "modulate", Color.WHITE, FLASH_TIME)
	_seen_coins = player.progress.coins


func _column(columns: Control, title: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.add_child(UiKit.label(title, 24, UiKit.DIM))
	columns.add_child(column)
	return column


func _offer_item(column: Control, item: ItemConfig) -> void:
	var title := item.title if item.pieces == 1 else "%s x%d" % [item.title, item.pieces]
	var owned := player.bag.count(item.id)
	if owned > 0 and item.kind != ItemConfig.Kind.CRYSTALS:
		title += "   (you have %d)" % owned
	if item.kind == ItemConfig.Kind.ARMOUR and player.bag.has_armour:
		_add_line(column, item.icon, title, item.note, "Yours", Callable())
	else:
		_add_line(column, item.icon, title, item.note, "%d coins" % item.price, _buy_item.bind(item), item.price)


func _offer_gun(column: Control, gun: GunConfig) -> void:
	if not player.bag.has_gun(gun):
		_add_line(column, gun.icon, gun.display_name, gun.note, "%d coins" % gun.price, _buy_gun.bind(gun), gun.price)
		return
	var done := player.bag.upgrades_of(gun)
	if not config.sells_upgrades:
		_add_line(column, gun.icon, gun.display_name, gun.note, "Yours", Callable())
	elif done >= config.upgrade_prices.size():
		_add_line(column, gun.icon, gun.display_name, "Fully upgraded", "Best", Callable())
	else:
		var price := config.upgrade_prices[done]
		var note := "Upgrade %d of %d: %d%% more damage, %d%% more shots" % [done + 1, config.upgrade_prices.size(),
				roundi(gun.damage_per_upgrade * 100.0), roundi(gun.magazine_per_upgrade * 100.0)]
		_add_line(column, gun.icon, gun.display_name, note, "%d coins" % price, _upgrade.bind(gun, price), price)


func _offer_loot(column: Control) -> void:
	var is_first := true
	for item in player.bag.catalog.items:
		if item.sells_for > 0 and player.bag.count(item.id) > 0:
			if is_first:
				column.add_child(UiKit.label("Elira buys", 24, UiKit.DIM))
				is_first = false
			var count := player.bag.count(item.id)
			_add_line(column, item.icon, "%s x%d" % [item.title, count], "%d coins each" % item.sells_for,
					"Sell for %d" % (item.sells_for * count), _sell.bind(item))


func _add_line(column: Control, picture: Texture2D, title: String, note: String, word: String, action: Callable, price := 0) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	line.add_child(UiKit.icon(picture, 48))
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.custom_minimum_size.x = 400
	words.add_child(UiKit.label(title, 20))
	words.add_child(UiKit.label(note, 15, UiKit.DIM))
	line.add_child(words)
	var press := UiKit.button(word, action if action.is_valid() else func() -> void: pass, 140)
	press.add_theme_font_size_override("font_size", 19)
	press.disabled = not action.is_valid()
	if price > player.progress.coins:
		press.add_theme_color_override("font_color", UiKit.BAD)
	line.add_child(press)
	column.add_child(line)


func _buy_item(item: ItemConfig) -> void:
	if _pay(item.price, item.title):
		player.bag.add(item.id, item.pieces)
	_fill()


func _buy_gun(gun: GunConfig) -> void:
	if _pay(gun.price, gun.display_name):
		player.bag.add_gun(gun)
		player.gun.load_new(gun)
	_fill()


func _upgrade(gun: GunConfig, price: int) -> void:
	if _pay(price, gun.display_name):
		player.bag.upgrade(gun)
	_fill()


func _sell(item: ItemConfig) -> void:
	var count := player.bag.count(item.id)
	if player.bag.take(item.id, count):
		player.progress.add_coins(item.sells_for * count)
		_said = config.thanks.pick_random()
	_fill()


func _pay(price: int, title: String) -> bool:
	if not player.progress.pay(price):
		_said = config.too_poor
		refused.emit()
		return false
	_said = config.thanks.pick_random()
	bought.emit(title)
	return true
