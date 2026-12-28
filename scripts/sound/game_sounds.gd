class_name GameSounds
extends Node
## Gives everything that happens to Alex and his house its sound.

const DOOR_NEAR := 1.7

@export var clock: GameClock
@export var watch: NightWatch
@export var house: House
@export var player: Player
@export var dens: Dens
@export var owl: Owl
@export var task: DailyTask
@export var trap_layer: TrapLayer
@export var shop: ShopScreen
@export var wildlife: Wildlife

var _shot_end := Vector3.ZERO


func _ready() -> void:
	Settings.apply()
	Sounds.start()
	_hear_gun()
	_hear_alex()
	_hear_world()


func _hear_gun() -> void:
	var gun := player.gun
	gun.fired.connect(func(end: Vector3, _normal: Vector3, _hit: bool) -> void: _shot_end = end)
	gun.shot_done.connect(func(hit_a_body: bool) -> void:
		Sounds.play("guns/" + gun.config.id)
		if not hit_a_body and gun.config.blast_radius <= 0.0:
			Sounds.play_at("hits/ground", _shot_end))
	gun.reload_started.connect(func() -> void: Sounds.play("guns/reload"))
	gun.ran_dry.connect(func() -> void: Sounds.play("guns/dry"))
	gun.switched.connect(func(_gun: GunConfig) -> void: Sounds.play("guns/switch"))
	gun.arced.connect(func(_from: Vector3, to: Vector3) -> void: Sounds.play_at("guns/arc", to))
	gun.blasted.connect(func(at: Vector3, _radius: float) -> void: Sounds.play_at("guns/blast", at))
	gun.hit_landed.connect(func(hit: Hit) -> void: Sounds.play("hits/" + name_of(hit)))
	gun.kill_landed.connect(func(_hit: Hit) -> void: Sounds.play("hits/kill"))


static func name_of(hit: Hit) -> String:
	if hit.weak:
		return "weak"
	if hit.critical:
		return "crit"
	if hit.headshot:
		return "head"
	return "armour" if hit.armoured else "body"


func _hear_alex() -> void:
	player.was_hit.connect(func(_hit: Hit) -> void: Sounds.play("player/hurt"))
	player.died.connect(func() -> void: Sounds.play("player/die"))
	player.dodged.connect(func() -> void: Sounds.play("player/dodge"))
	player.quick_use_failed.connect(func(_why: String) -> void: Sounds.play("ui/no"))
	player.progress.levelled_up.connect(func(_level: int) -> void: Sounds.play("ui/level"))
	player.progress.coins_changed.connect(func(_coins: int, change: int) -> void:
		if change > 0:
			Sounds.play("ui/coins"))
	player.bag.item_used.connect(func(item: ItemConfig) -> void:
		Sounds.play("ui/potion" if item.kind == ItemConfig.Kind.POTION else "ui/eat"))
	player.bag.item_gained.connect(func(item: ItemConfig, _count: int) -> void:
		Sounds.play("ui/armour" if item.kind == ItemConfig.Kind.ARMOUR else "ui/item"))
	shop.bought.connect(func(_title: String) -> void: Sounds.play("ui/buy"))
	shop.refused.connect(func() -> void: Sounds.play("ui/no"))
	task.finished.connect(func(_task: TaskConfig) -> void: Sounds.play("ui/task"))


func _hear_world() -> void:
	clock.phase_changed.connect(func(phase: GameClock.Phase) -> void:
		if phase == GameClock.Phase.NIGHT:
			Sounds.play("ui/nightfall")
		elif phase == GameClock.Phase.DAY:
			Sounds.play("ui/dawn"))
	watch.ended.connect(func(won: bool, _reason: String) -> void: Sounds.play("ui/win" if won else "ui/lose"))
	watch.pack.boss_came.connect(func(_boss: Monster) -> void: Sounds.play("ui/warning"))
	house.struck.connect(_on_house_struck)
	house.destroyed.connect(func() -> void: Sounds.play_at("world/house_break", house.global_position))
	house.door.broken.connect(func() -> void: Sounds.play_at("world/door_break", house.door.global_position))
	trap_layer.placed.connect(func(_trap: TrapConfig) -> void: Sounds.play("world/place"))
	dens.entered.connect(func(_den: Den) -> void: Sounds.play("world/enter"))
	dens.left.connect(func() -> void: Sounds.play("world/enter"))
	dens.page_found.connect(func(_number: int) -> void: Sounds.play("ui/page"))
	owl.spoke.connect(func(_text: String) -> void: Sounds.play_at("animals/owl", owl.global_position))


func _on_house_struck(_damage: float, at: Vector3) -> void:
	var is_door := not house.door.is_broken and at.distance_to(house.door.global_position + Vector3.UP) < DOOR_NEAR
	Sounds.play_at("world/door_hit" if is_door else "world/wall_hit", at)
