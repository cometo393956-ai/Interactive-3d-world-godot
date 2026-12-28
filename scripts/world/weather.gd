class_name Weather
extends Node
## The special nights: fog, a blizzard and the blood moon. DayNight and the
## snowfall show it, and the monsters see less or run faster.

const TELL_INTERVAL := 0.5

@export var config: WeatherConfig
@export var clock: GameClock
@export var pack: VillaMonsters

var event := NightPlan.Event.NONE
## 0 a normal night, 1 all of it.
var strength := 0.0

var _tell_left := 0.0


func _process(delta: float) -> void:
	var tonight := pack.plan().event
	if strength <= 0.0 or event == NightPlan.Event.NONE:
		event = tonight
	var is_time := clock.is_night() or (clock.phase == GameClock.Phase.EVENING and clock.hour >= config.gathers_at)
	var goal := 1.0 if is_time and event == tonight and event != NightPlan.Event.NONE else 0.0
	strength = move_toward(strength, goal, delta / config.fade_time)
	_tell_left -= delta
	if _tell_left <= 0.0:
		_tell_left = TELL_INTERVAL
		_tell_monsters()


## Added to the haze in the air.
func haze() -> float:
	match event:
		NightPlan.Event.FOG: return config.fog_haze * strength
		NightPlan.Event.BLIZZARD: return config.storm_haze * strength
	return 0.0


## 0 clear air, 1 fog or driven snow all around.
func thickness() -> float:
	return strength if event == NightPlan.Event.FOG or event == NightPlan.Event.BLIZZARD else 0.0


## 0 calm, 1 a storm.
func storm() -> float:
	return strength if event == NightPlan.Event.BLIZZARD else 0.0


func blood() -> float:
	return strength if event == NightPlan.Event.BLOOD_MOON else 0.0


func _tell_monsters() -> void:
	var sight := 1.0
	if event == NightPlan.Event.FOG:
		sight = lerpf(1.0, config.fog_sight, strength)
	elif event == NightPlan.Event.BLIZZARD:
		sight = lerpf(1.0, config.storm_sight, strength)
	for monster in pack.living():
		monster.sight_scale = sight
		monster.haste = lerpf(1.0, config.haste, blood())
