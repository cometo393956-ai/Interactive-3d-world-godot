class_name ItemConfig
extends Resource
## Something Alex can carry. One file per item in data/items/, all of them
## listed in data/items/catalog.tres.

enum Kind { FOOD, POTION, CRYSTALS, ARMOUR, TRAP, LOOT }

@export var id: StringName
@export var title := "Item"
## One short line for the shop and the bag.
@export var note := ""
@export var kind := Kind.FOOD
@export var icon: Texture2D
## Coins Elira asks. 0 means she does not sell it.
@export var price := 0
## How many he gets for that price.
@export var pieces := 1
## Coins Elira pays for one. 0 means she does not want it.
@export var sells_for := 0

@export_group("When used")
## Share of the hunger bar it fills.
@export_range(0.0, 1.0) var fills := 0.0
@export var heals := 0.0
@export var effect := Effects.Kind.NONE
@export var effect_seconds := 120.0


func is_usable() -> bool:
	return kind == Kind.FOOD or kind == Kind.POTION
