class_name SoundConfig
extends Resource
## How loud and how far away the sounds of the game are heard. The names are
## those of the files in assets/sounds, without the number at the end.

@export_group("Sounds")
## Decibels added to a sound.
@export var volumes: Dictionary[String, float] = {}
## Metres at which a sound in the world can still be heard.
@export var reach := 60.0
@export var reaches: Dictionary[String, float] = {}
## Every time a sound is a little higher or lower, by at most this share.
@export_range(0.0, 0.5) var pitch_spread := 0.06
## The same sound does not start again within this many seconds.
@export var least_gap := 0.045
@export var players := 14
@export var world_players := 24

@export_group("Monsters")
## Shortest and longest silence of a monster that sees nobody, and of one
## that hunts Alex, in seconds.
@export var calm_pause := Vector2(9.0, 24.0)
@export var hunt_pause := Vector2(4.0, 10.0)
## Monsters of one kind do not all cry at the same moment.
@export var voice_gap := 0.35
@export var voice_reach := 55.0
## A boss is heard from farther away.
@export var boss_voice_reach := 170.0

@export_group("Music")
@export var fade_time := 3.0
## Decibels added to a piece of music or a sound that goes on and on.
@export var music_volumes: Dictionary[String, float] = {}
## The wind is this much softer inside the house.
@export var indoor_drop := -11.0
## And this much louder in a blizzard.
@export var storm_gain := 9.0
