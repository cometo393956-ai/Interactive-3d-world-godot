class_name TaskConfig
extends Resource
## One of Miss Lucy's daily tasks. One file per task in data/tasks/.

enum Kind { HUNT, HEADSHOTS, TREE_HEADSHOTS, FLYTRAP_BITES, TRAP_VICTIMS, KILLS, DAY_KILLS, DOOR_HOLDS }

@export var id: StringName
## As it stands on the screen, such as "3 headshots from a tree".
@export var title := ""
## How the owl puts it.
@export_multiline var words := ""
@export var kind := Kind.HUNT
@export var goal := 1
## The animal or monster it is about. Empty means any.
@export var target: StringName
