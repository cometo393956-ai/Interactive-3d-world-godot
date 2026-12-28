class_name TrapRules
extends Resource
## Where traps may stand and which kinds there are. Edit data/config/traps.tres.

@export var kinds: Array[TrapConfig] = []
## No farther from the house than this.
@export var house_range := 45.0
@export var most := 12
## Metres between two traps, and in front of Alex.
@export var gap := 1.6
@export var reach := 2.4
