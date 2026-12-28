extends CanvasLayer
## FPS counter, clock, health bars, night news, prompts, hit flash, control
## hints, ammo and crosshair.

const UPDATE_INTERVAL := 0.25
const HURT_TIME := 0.5
const NEWS_TIME := 4.0
const FADE_TIME := 0.8
const ALARM_TIME := 1.5
const SLEEP_TIME := 2.0

@export var player: Player
@export var clock: GameClock
@export var house: House
@export var watch: NightWatch
@export var forest: Forest

var _elapsed := 0.0
var _frames := 0
var _news_left := 0.0
var _alarm_left := 0.0

@onready var _fps: Label = $Fps
@onready var _ammo: Label = $Ammo
@onready var _clock: Label = $Clock
@onready var _status: Label = $Status
@onready var _news: Label = $News
@onready var _alarm: Label = $Alarm
@onready var _prompt: Label = $Prompt
@onready var _hurt: ColorRect = $Hurt
@onready var _sleep: ColorRect = $Sleep


func _ready() -> void:
	$Crosshair.setup(player)
	player.gun.ammo_changed.connect(_show_ammo)
	player.gun.reload_started.connect(func() -> void: _ammo.text = "Reloading")
	_show_ammo(player.gun.ammo)
	player.was_hit.connect(_show_hurt)
	$Bars/Alex.health = player.health
	$Bars/House.health = house.health
	$Bars/Door.health = house.door.health
	house.struck.connect(_show_alarm)
	for tree in forest.climb_trees:
		tree.struck.connect(_show_grip)
	watch.announced.connect(_show_news)
	watch.slept.connect(_show_sleep)
	watch.ended.connect(func(_won: bool, _reason: String) -> void: hide())


func _show_ammo(ammo: int) -> void:
	_ammo.text = "%s   %d / %d" % [player.gun.config.display_name, ammo, player.gun.config.magazine_size]


func _show_hurt(_hit: Hit) -> void:
	_hurt.color.a = 0.4
	create_tween().tween_property(_hurt, "color:a", 0.0, HURT_TIME)


func _show_news(text: String) -> void:
	_news.text = text
	_news_left = NEWS_TIME


func _show_alarm(_damage: float, at: Vector3) -> void:
	_alarm.text = "Monsters are hitting the %s!" % house.place_name(at)
	_alarm_left = ALARM_TIME


func _show_grip(grip: float) -> void:
	if grip <= 0.0:
		_alarm.text = "They shook you out of the tree!"
	elif grip < 0.3:
		_alarm.text = "You are losing your hold! %d%%" % ceili(grip * 100.0)
	else:
		_alarm.text = "Monsters are hitting your tree! Hold: %d%%" % ceili(grip * 100.0)
	_alarm_left = ALARM_TIME


func _show_sleep() -> void:
	_sleep.color.a = 1.0
	create_tween().tween_property(_sleep, "color:a", 0.0, SLEEP_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _process(delta: float) -> void:
	_clock.text = clock.clock_text()
	_status.text = watch.status_text()
	_news_left = maxf(_news_left - delta, 0.0)
	_news.modulate.a = minf(_news_left / FADE_TIME, 1.0)
	_alarm_left = maxf(_alarm_left - delta, 0.0)
	_alarm.modulate.a = minf(_alarm_left / FADE_TIME, 1.0)
	_show_prompt(player.interactor.target)
	_count_frame(delta)


func _show_prompt(thing: Interactable) -> void:
	_prompt.visible = thing != null
	if thing != null:
		_prompt.text = "E   " + thing.prompt if thing.is_usable else thing.prompt


func _count_frame(delta: float) -> void:
	_elapsed += delta
	_frames += 1
	if _elapsed < UPDATE_INTERVAL:
		return
	var size := get_window().size
	_fps.text = "%d FPS   %.1f ms   %d x %d" % [
		roundi(_frames / _elapsed), 1000.0 * _elapsed / _frames, size.x, size.y]
	_elapsed = 0.0
	_frames = 0
