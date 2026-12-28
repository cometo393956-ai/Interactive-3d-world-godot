class_name HouseConfig
extends Resource
## How much the house can take. Edit data/config/house.tres.

@export var max_health := 1500.0
@export var door_health := 400.0
## Share of the full health repaired every morning. The door is always mended.
@export_range(0.0, 1.0) var morning_repair := 0.35
