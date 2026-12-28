class_name Hit
extends RefCounted
## One shot, blow or bite landing on something that has Health.

var damage := 0.0
var headshot := false
## On a boss's weak point.
var weak := false
## On a part that is hard to hurt.
var armoured := false
## A lucky headshot that does much more.
var critical := false
## The target had not noticed Alex.
var stealth := false
## Monsters that see it blame Alex. False for a flytrap's bite.
var from_alex := true
var position := Vector3.ZERO
## Who was hit by a shot of Alex.
var victim: Node3D
## The way the shot was travelling.
var direction := Vector3.FORWARD
## Speed a blow knocks its victim back with.
var push := 0.0
var burn_damage_per_second := 0.0
var burn_duration := 0.0
## Its victim moves at this share of its speed for some seconds.
var slow_scale := 1.0
var slow_seconds := 0.0
