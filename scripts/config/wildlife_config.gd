class_name WildlifeConfig
extends Resource
## The animals of the valley. Edit data/config/wildlife.tres.

@export var kinds: Array[AnimalConfig] = []
## They live no closer to the house and to the villa than this.
@export var house_distance := 24.0
@export var villa_distance := 38.0
## New ones never appear closer to Alex than this.
@export var player_distance := 35.0
## Farther from Alex than this they stand still.
@export var active_range := 110.0
## A dead animal stays this many seconds.
@export var corpse_time := 180.0
## Animals live within this distance of the house.
@export var land_radius := 210.0
