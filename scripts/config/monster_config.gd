class_name MonsterConfig
extends Resource
## Everything that makes one monster different from another. One file per
## monster in data/monsters/.

@export var display_name := "Monster"
@export var scene: PackedScene
@export var max_health := 120.0

@export_group("Movement")
@export var wander_speed := 1.1
@export var march_speed := 2.4
@export var chase_speed := 5.4
@export var acceleration := 16.0
@export var turn_speed := 8.0
## Shortest and longest rest between two walks, in seconds.
@export var wander_pause := Vector2(2.0, 6.0)

@export_group("Senses")
## At night it attacks Alex when it sees him this close.
@export var sight_range := 30.0
## Sight range while Alex crouches, compared with standing.
@export var crouch_sight_scale := 0.5
## Shooting one monster alerts the others within this distance.
@export var alert_radius := 25.0
## Seconds it stares before it charges.
@export var alert_time := 0.7
## Seconds before it gives up: Alex out of the gate by day, unseen by night.
@export var give_up_time := 2.0
## At night it also gives up when Alex is farther away than this.
@export var lose_range := 50.0

@export_group("Attack")
@export var attack_range := 1.9
@export var attack_damage := 12.0
## Damage to the house and its door.
@export var house_damage := 8.0
## Speed it knocks Alex back with.
@export var attack_push := 6.0
## Seconds from raising its claws to the blow: the time to dodge.
@export var windup_time := 0.5
@export var recover_time := 0.7

@export_group("When hit")
## Seconds a shot stops it in its tracks.
@export var stagger_time := 0.15
@export var corpse_time := 6.0
