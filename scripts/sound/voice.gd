class_name Voice
extends AudioStreamPlayer3D
## The voice of a monster or an animal. The recordings are called
## voices/<name>_<cry>: idle, notice, attack, hurt and die.

# A cry is not cut off by a less important one.
const WEIGHTS: Dictionary[StringName, int] = {&"idle": 0, &"hurt": 1, &"attack": 2, &"notice": 3, &"feed": 3, &"breath": 3, &"die": 4}
const HURT_GAP := 0.3
const HEAD := 1.4

# Cry -> when a monster with this voice gave it last, in milliseconds.
static var _heard: Dictionary[String, int] = {}

var _who := ""
var _weight := 0
var _pause := 0.0
var _is_hunting := false
var _is_silent := false


func _init(who: StringName, is_boss := false) -> void:
	_who = "voices/%s_" % who
	bus = Sounds.BUS
	position.y = HEAD
	Sounds.set_reach(self, Sounds.config.boss_voice_reach if is_boss else Sounds.config.voice_reach)
	_pause = randf_range(1.0, Sounds.config.calm_pause.y)


func listen_to(health: Health) -> void:
	health.damaged.connect(func(_hit: Hit) -> void: say(&"hurt"))
	health.died.connect(func(_hit: Hit) -> void:
		say(&"die")
		_is_silent = true)


func show_mood(is_hunting: bool) -> void:
	if is_hunting and not _is_hunting:
		_pause = minf(_pause, Sounds.config.hunt_pause.y)
	_is_hunting = is_hunting


func say(cry: StringName) -> void:
	var sound := _who + cry
	if _is_silent or not is_inside_tree() or not Sounds.has(sound) or (playing and WEIGHTS[cry] < _weight):
		return
	var now := Time.get_ticks_msec()
	var gap := HURT_GAP if cry == &"hurt" else Sounds.config.voice_gap
	if cry != &"die" and now - _heard.get(sound, -10000) < gap * 1000.0:
		return
	_heard[sound] = now
	_weight = WEIGHTS[cry]
	stream = Sounds.pick(sound)
	volume_db = Sounds.volume_of("voices")
	pitch_scale = Sounds.any_pitch()
	if not Sounds.is_mute:
		play()


func _process(delta: float) -> void:
	_pause -= delta
	if _pause <= 0.0 and not _is_silent:
		var range_now := Sounds.config.hunt_pause if _is_hunting else Sounds.config.calm_pause
		_pause = randf_range(range_now.x, range_now.y)
		say(&"idle")
