class_name Hit
extends RefCounted
## One shot landing on something that has Health.

var damage := 0.0
var headshot := false
var position := Vector3.ZERO
## The way the shot was travelling.
var direction := Vector3.FORWARD
var burn_damage_per_second := 0.0
var burn_duration := 0.0
