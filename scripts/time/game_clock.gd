class_name GameClock
extends Node
## The time of day. It stops with the game when paused.

signal phase_changed(phase: Phase)

enum Phase { DAY, EVENING, NIGHT }

const PHASE_NAMES: Array[String] = ["Day", "Evening", "Night"]

@export var config: TimeConfig

## Counts up every morning when the day phase begins.
var day := 1
## 0 to 24.
var hour := 0.0
var phase := Phase.DAY


func _ready() -> void:
	hour = config.start_hour
	phase = _phase_at(hour)


func _physics_process(delta: float) -> void:
	advance(delta * 24.0 / (config.real_minutes_per_day * 60.0))


func _unhandled_input(event: InputEvent) -> void:
	if config.skip_key_enabled and event.is_action_pressed("skip_time"):
		skip_to_next_phase()


func is_night() -> bool:
	return phase == Phase.NIGHT


func advance(hours: float) -> void:
	hour = fposmod(hour + hours, 24.0)
	var now := _phase_at(hour)
	if now == phase:
		return
	phase = now
	if phase == Phase.DAY:
		day += 1
	phase_changed.emit(phase)


## Day to evening, evening to night, night to the next morning.
func skip_to_next_phase() -> void:
	var next := (phase + 1) % Phase.size()
	advance(fposmod(config.skip_hours[next] - hour, 24.0))


func clock_text() -> String:
	var minutes := int(hour * 60.0)
	@warning_ignore("integer_division")
	return "Day %d   %02d:%02d   %s" % [day, minutes / 60, minutes % 60, PHASE_NAMES[phase]]


func _phase_at(at: float) -> Phase:
	if at >= config.night_starts or at < config.day_starts:
		return Phase.NIGHT
	return Phase.EVENING if at >= config.evening_starts else Phase.DAY
