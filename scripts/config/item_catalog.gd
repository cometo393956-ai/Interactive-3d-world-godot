class_name ItemCatalog
extends Resource
## Every item in the game, in the order they are shown.

@export var items: Array[ItemConfig] = []
@export var effects: EffectConfig


func find(id: StringName) -> ItemConfig:
	for item in items:
		if item.id == id:
			return item
	return null
