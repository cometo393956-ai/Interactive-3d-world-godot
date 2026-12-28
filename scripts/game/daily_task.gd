class_name DailyTask
extends Node
## Miss Lucy's task of the day. It is optional and lasts until the next dawn.

signal began(task: TaskConfig)
signal progressed(task: TaskConfig, count: int)
signal finished(task: TaskConfig)
signal missed(task: TaskConfig)

@export var config: OwlConfig
@export var clock: GameClock
@export var player: Player
@export var pack: VillaMonsters
@export var house: House
@export var wildlife: Wildlife
@export var flytraps: Flytraps
@export var trap_layer: TrapLayer

var task: TaskConfig
var count := 0
var is_done := false

# The tasks of this exam, in the order they come.
var _order: Array[int] = []


func _ready() -> void:
	add_to_group(Progress.SAVED)
	_shuffle()
	player.gun.hit_landed.connect(_on_hit)
	pack.monster_died.connect(_on_monster_died)
	wildlife.hunted.connect(func(kind: AnimalConfig) -> void: _count(TaskConfig.Kind.HUNT, kind.id))
	trap_layer.went_off.connect(func(victims: int) -> void: _count(TaskConfig.Kind.TRAP_VICTIMS, &"", victims))
	if flytraps.traps.is_empty():
		await flytraps.ready
	for flytrap in flytraps.traps:
		flytrap.bit.connect(func(victim: Node3D) -> void:
			if victim is Monster:
				_count(TaskConfig.Kind.FLYTRAP_BITES, (victim as Monster).config.id))


## Morning: the old task is over and a new one begins.
func start_day(day: int) -> void:
	task = config.tasks[_order[(day - 1) % _order.size()]]
	count = 0
	is_done = false
	began.emit(task)


## Call it at dawn, before the door is mended.
func end_day() -> void:
	if task == null or is_done:
		return
	if task.kind == TaskConfig.Kind.DOOR_HOLDS and not house.door.is_broken:
		_count(TaskConfig.Kind.DOOR_HOLDS, &"")
	if not is_done:
		missed.emit(task)


func text() -> String:
	if task == null:
		return ""
	if is_done:
		return "Task done: %s" % task.title
	return "Task: %s" % task.title if task.goal == 1 else "Task: %s   (%d of %d)" % [task.title, count, task.goal]


func save_key() -> String:
	return "task"


func to_save() -> Dictionary:
	return {"order": _order.duplicate(), "task": task.id if task != null else &"", "count": count, "done": is_done}


func from_save(data: Dictionary) -> void:
	var order: Array[int] = []
	order.assign(data.order)
	if order.size() == config.tasks.size():
		_order = order
	task = null
	for one in config.tasks:
		if one.id == StringName(data.task):
			task = one
	count = int(data.count)
	is_done = data.done


## The first task stays first, because it is an easy one.
func _shuffle() -> void:
	_order.clear()
	for i in range(1, config.tasks.size()):
		_order.append(i)
	_order.shuffle()
	_order.push_front(0)


func _count(kind: TaskConfig.Kind, target: StringName, amount := 1) -> void:
	if task == null or is_done or task.kind != kind or (task.target != &"" and task.target != target) or amount <= 0:
		return
	count = mini(count + amount, task.goal)
	progressed.emit(task, count)
	if count < task.goal:
		return
	is_done = true
	player.progress.add_xp(config.task_xp)
	player.progress.add_coins(config.task_coins)
	finished.emit(task)


func _on_hit(hit: Hit) -> void:
	if hit.headshot:
		_count(TaskConfig.Kind.HEADSHOTS, &"")
		if player.is_perched():
			_count(TaskConfig.Kind.TREE_HEADSHOTS, &"")


func _on_monster_died(monster: Monster) -> void:
	_count(TaskConfig.Kind.KILLS, monster.config.id)
	if not clock.is_night():
		_count(TaskConfig.Kind.DAY_KILLS, monster.config.id)
