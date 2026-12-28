class_name Hit
extends RefCounted
## One shot, blow or bite landing on something that has Health.

var damage := 0.0
var headshot := false
## The target had not noticed Alex.
var stealth := false
## Monsters that see it blame Alex. False for a flytrap's bite.
var from_alex := true
var position := Vector3.ZERO
## The way the shot was travelling.
var direction := Vector3.FORWARD
## Speed a blow knocks its victim back with.
var push := 0.0
var burn_damage_per_second := 0.0
var burn_duration := 0.0
