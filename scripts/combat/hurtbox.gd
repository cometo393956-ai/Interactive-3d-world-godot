class_name Hurtbox
extends Area3D
## A part of a body that shots can hit. Put it on the "hurtbox" layer.

@export var health: Health
@export var is_head := false
## A boss takes more damage here.
@export var multiplier := 1.0
