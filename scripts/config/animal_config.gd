class_name AnimalConfig
extends Resource
## One kind of animal to hunt. One file per kind in data/animals/.

@export var id: StringName
@export var title := "Animal"
@export var scene: PackedScene
@export var max_health := 60.0
## Its cry, from assets/sounds/animals/.
@export var cry := ""
## Item id -> how many Alex takes from it.
@export var loot: Dictionary[StringName, int] = {}

@export_group("How many")
@export var groups := 3
@export var group_size := Vector2i(1, 3)
## Metres between those of one group.
@export var group_spread := 5.0

@export_group("Movement")
@export var walk_speed := 1.0
@export var run_speed := 8.0
@export var acceleration := 14.0
@export var turn_speed := 6.0
## Metres it wanders from where it lives.
@export var roam := 14.0
@export var pause := Vector2(4.0, 12.0)

@export_group("Fear")
## It runs from Alex when he is this close, and half that when he crouches.
@export var fear_range := 18.0
@export var crouch_scale := 0.4
## A shot this close scares it too.
@export var shot_range := 45.0
## Metres it runs before it calms down.
@export var flight := Vector2(30.0, 50.0)
