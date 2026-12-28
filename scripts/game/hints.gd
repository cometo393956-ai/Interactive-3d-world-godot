class_name Hints
extends Node
## Notices the first time something new appears and tells the player about it,
## once. A new story starts with none of them shown.

signal shown(title: String, text: String, seconds: float)

const LOOK_INTERVAL := 0.4
const WAIT_FIRST := 2.0

@export var config: HintsConfig
@export var player: Player
@export var clock: GameClock
@export var watch: NightWatch
@export var house: House
@export var dens: Dens
@export var owl: Owl
@export var weather: Weather
@export var wildlife: Wildlife
@export var flytraps: Flytraps
@export var forest: Forest
## Name of a hint -> the thing it is about.
@export var places: Dictionary[StringName, NodePath] = {}

var _waiting: Array[StringName] = []
var _pause := WAIT_FIRST
var _look_left := 0.0


func _ready() -> void:
	tell(&"walk")
	tell(&"shoot")
	clock.phase_changed.connect(_on_phase_changed)
	house.struck.connect(func(_damage: float, _at: Vector3) -> void: tell(&"house_hit"))
	player.progress.levelled_up.connect(func(_level: int) -> void: tell(&"level"))
	player.bag.item_gained.connect(_on_item)
	player.bag.changed.connect(func() -> void:
		if player.bag.guns.size() > 1:
			tell(&"new_gun"))
	dens.page_found.connect(func(_number: int) -> void: tell(&"page"))
	watch.pack.boss_came.connect(func(boss: Monster) -> void: tell(boss.config.id))
	dens.boss_woke.connect(func(boss: DenMonster) -> void: tell(boss.config.id))


## Shows it if it was never shown before.
func tell(moment: StringName) -> void:
	if not Settings.hints or not config.notes.has(moment) or moment in _waiting or String(moment) in Game.profile.hints:
		return
	_waiting.append(moment)


func _process(delta: float) -> void:
	if watch.is_over:
		return
	_pause -= delta
	if _pause <= 0.0 and not _waiting.is_empty():
		_show(_waiting.pop_front())
	_look_left -= delta
	if _look_left <= 0.0:
		_look_left = LOOK_INTERVAL
		_look_around()


func _show(moment: StringName) -> void:
	Game.profile.hints.append(String(moment))
	if Game.keeps_files:
		Game.keep_profile()
	var note := config.notes[moment]
	var seconds := config.stay + note[1].length() * config.per_letter
	_pause = seconds + config.pause
	shown.emit(note[0], note[1], seconds)


func _look_around() -> void:
	if player.hunger.is_low():
		tell(&"hungry")
	if player.health.current < player.health.max_health * config.hurt_below and player.bag.count(&"potion") > 0:
		tell(&"hurt")
	if player.bag.crystals < config.few_crystals:
		tell(&"crystals")
	if watch.is_cleared:
		tell(&"cleared")
	if dens.den != null:
		for guard in dens.den.guards:
			if _is_seen(guard.global_position, config.den_monster_near):
				tell(guard.config.voice_name())
		var hall := dens.den as VillaHall
		if hall != null and hall.portal != null and _is_seen(hall.portal.global_position, config.den_monster_near):
			tell(&"portal")
		return
	for monster in watch.pack.living():
		if _is_seen(monster.global_position, config.monster_near):
			tell(monster.config.id)
	for animal in wildlife.living():
		if _is_seen(animal.global_position, config.animal_near):
			tell(&"animal")
	for trap in flytraps.traps:
		if _is_seen(trap.global_position, config.place_near):
			tell(&"flytrap")
	for tree in forest.climb_trees:
		if _is_seen(tree.global_position, config.tree_near):
			tell(&"tree")
	for place in dens.config.places:
		if place.plan.is_empty() and Vector2(player.global_position.x, player.global_position.z).distance_to(place.mouth) < config.place_near:
			tell(&"cave")
	for moment in places:
		if player.global_position.distance_to((get_node(places[moment]) as Node3D).global_position) < config.wide_places.get(moment, config.place_near):
			tell(moment)
	if weather.strength > 0.5:
		match weather.event:
			NightPlan.Event.FOG: tell(&"fog")
			NightPlan.Event.BLIZZARD: tell(&"blizzard")
			NightPlan.Event.BLOOD_MOON: tell(&"blood_moon")


## Close enough and on the screen.
func _is_seen(at: Vector3, near: float) -> bool:
	var camera := get_viewport().get_camera_3d()
	return player.global_position.distance_to(at) < near and camera != null and camera.is_position_in_frustum(at + Vector3.UP)


func _on_phase_changed(phase: GameClock.Phase) -> void:
	match phase:
		GameClock.Phase.EVENING: tell(&"evening")
		GameClock.Phase.NIGHT: tell(&"night")
		GameClock.Phase.DAY: tell(&"morning")


func _on_item(item: ItemConfig, _count: int) -> void:
	if item.id == &"gem":
		tell(&"gem")
	elif item.kind == ItemConfig.Kind.TRAP:
		tell(&"trap")
	elif item.is_usable():
		tell(&"food")
