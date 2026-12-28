class_name VillaConfig
extends Resource
## Who lives in the villa. Edit data/config/villa.tres.

@export var monster: MonsterConfig
## Monsters in the grounds each morning.
@export var monster_count := 6
## How many of them march to the house at night. The rest guard the villa.
@export var marcher_count := 3
## New monsters appear at least this far from Alex when they can.
@export var spawn_distance := 20.0
