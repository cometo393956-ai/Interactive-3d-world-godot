class_name Mood
extends Node
## Chooses the music and the sound of the air: quiet by day, tense at night,
## and another piece for caves, for the villa and for every boss.

@export var clock: GameClock
@export var watch: NightWatch
@export var dens: Dens
@export var house: House
@export var player: Player
@export var weather: Weather

var _boss: Node3D

@onready var _music: MusicBox = $Music
@onready var _air: MusicBox = $Air
@onready var _echo := AudioServer.get_bus_index(Sounds.BUS)


func _ready() -> void:
	watch.pack.boss_came.connect(func(boss: Node3D) -> void: _boss = boss)
	dens.boss_woke.connect(func(boss: Node3D) -> void: _boss = boss)
	dens.left.connect(func() -> void: _boss = null)


func _process(_delta: float) -> void:
	_music.change_to(wanted_music())
	var den := dens.den
	_air.change_to("wind" if den == null else ("hall" if den is VillaHall else "cave"))
	var is_inside := den == null and house.is_inside(player.global_position)
	_air.gain = (Sounds.config.indoor_drop if is_inside else 0.0) + (weather.storm() * Sounds.config.storm_gain if den == null else 0.0)
	# Only the hall of a cave gives an echo.
	if AudioServer.is_bus_effect_enabled(_echo, 0) != (den != null):
		AudioServer.set_bus_effect_enabled(_echo, 0, den != null)


func _exit_tree() -> void:
	AudioServer.set_bus_effect_enabled(_echo, 0, false)


func wanted_music() -> String:
	if watch.is_over:
		return ""
	if is_instance_valid(_boss) and not (_boss.get("health") as Health).is_dead():
		return "boss"
	if dens.den != null:
		return "villa" if dens.den is VillaHall else "cave"
	if clock.is_night():
		return "calm" if watch.is_cleared else "night"
	return "day"
