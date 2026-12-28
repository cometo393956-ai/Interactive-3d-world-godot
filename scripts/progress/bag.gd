class_name Bag
extends Node
## What Alex carries: food and other items, crystals for his guns, the guns
## themselves with their upgrades, and armour.

signal changed
signal item_used(item: ItemConfig)
signal item_gained(item: ItemConfig, count: int)

const FULL := 0.999

@export var catalog: ItemCatalog
@export var config: ProgressConfig
## All guns there are, in the order of the number keys.
@export var all_guns: Array[GunConfig] = []

## Item id -> how many.
var items: Dictionary[StringName, int] = {}
## Ammo for every gun, besides what is loaded.
var crystals := 0
var has_armour := false
## Gun id -> upgrades bought, 0 to 2.
var guns: Dictionary[StringName, int] = {}

var _spare_left := 0.0

@onready var _player: Player = owner


func _ready() -> void:
	add_to_group(Progress.SAVED)
	crystals = config.start_crystals
	items.assign(config.start_items)
	guns[all_guns[0].id] = 0


func _physics_process(delta: float) -> void:
	if crystals >= config.spare_crystals or _player.gun.ammo > 0 or _player.gun.is_reloading():
		_spare_left = config.spare_time
		return
	_spare_left -= delta
	if _spare_left <= 0.0:
		_spare_left = config.spare_time
		crystals += 1
		changed.emit()


func count(id: StringName) -> int:
	return items.get(id, 0)


func add(id: StringName, amount := 1) -> void:
	var item := catalog.find(id)
	if item.kind == ItemConfig.Kind.CRYSTALS:
		crystals += amount
	elif item.kind == ItemConfig.Kind.ARMOUR:
		has_armour = true
	else:
		items[id] = count(id) + amount
	item_gained.emit(item, amount)
	changed.emit()


## False when he has not got that many.
func take(id: StringName, amount := 1) -> bool:
	if count(id) < amount:
		return false
	items[id] -= amount
	if items[id] == 0:
		items.erase(id)
	changed.emit()
	return true


## Takes up to this many crystals for a gun.
func take_crystals(amount: int) -> int:
	var taken := mini(amount, crystals)
	crystals -= taken
	changed.emit()
	return taken


## Why he cannot eat or drink this now. Empty when he can.
func reason_not_to_use(item: ItemConfig) -> String:
	if not item.is_usable() or count(item.id) == 0 or _player.is_dead():
		return "Not now"
	var is_full := _player.hunger.fullness >= FULL
	var is_healthy := _player.health.current >= _player.health.max_health
	if item.kind == ItemConfig.Kind.POTION and is_healthy:
		return "You are healthy"
	if item.kind == ItemConfig.Kind.FOOD and is_full and (item.heals == 0.0 or is_healthy) and item.effect == Effects.Kind.NONE:
		return "You are full"
	return ""


## Eats or drinks one. False when it would be wasted.
func use(id: StringName) -> bool:
	var item := catalog.find(id)
	if reason_not_to_use(item) != "" or not take(id):
		return false
	_player.hunger.eat(item.fills)
	_player.health.heal(item.heals)
	_player.effects.begin(item.effect, item.effect_seconds)
	item_used.emit(item)
	return true


## The food for the quick key: the cheapest that is not wasted.
func next_food() -> ItemConfig:
	for item in catalog.items:
		if item.kind == ItemConfig.Kind.FOOD and reason_not_to_use(item) == "":
			return item
	return null


func add_gun(gun: GunConfig) -> void:
	if not guns.has(gun.id):
		guns[gun.id] = 0
		changed.emit()


func has_gun(gun: GunConfig) -> bool:
	return guns.has(gun.id)


func upgrades_of(gun: GunConfig) -> int:
	return guns.get(gun.id, 0)


func upgrade(gun: GunConfig) -> void:
	guns[gun.id] += 1
	changed.emit()


## The guns he owns, in the order of the number keys.
func owned_guns() -> Array[GunConfig]:
	return all_guns.filter(has_gun)


func save_key() -> String:
	return "bag"


func to_save() -> Dictionary:
	return {"items": items.duplicate(), "crystals": crystals, "armour": has_armour,
			"guns": guns.duplicate(), "loaded": _player.gun.loaded_to_save(), "gun": _player.gun.config.id}


func from_save(data: Dictionary) -> void:
	items.clear()
	for id: String in data.items:
		items[StringName(id)] = int(data.items[id])
	crystals = int(data.crystals)
	has_armour = data.armour
	guns.clear()
	for id: String in data.guns:
		guns[StringName(id)] = int(data.guns[id])
	_player.gun.loaded_from_save(data.loaded, StringName(data.gun))
	changed.emit()
