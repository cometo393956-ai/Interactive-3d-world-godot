class_name Exam
extends Node
## Keeps count of what Alex does during his exam, pays him for the monsters
## that die, and works out his grade.

## A new day: what happened since the last one, for the dawn report.
signal dawned(report: Dictionary)

@export var config: ExamConfig
@export var pack: VillaMonsters
@export var house: House
@export var player: Player
@export var dens: Dens

var shots := 0
var hits := 0
var headshots := 0
var kills := 0
var deaths := 0
## Share of its health the house had left at each dawn.
var dawns: Array[float] = []

var _today := _new_report()


func _ready() -> void:
	add_to_group(Progress.SAVED)
	player.gun.shot_done.connect(_on_shot)
	player.gun.hit_landed.connect(_on_hit)
	pack.monster_died.connect(_on_monster_died)
	house.struck.connect(func(damage: float, _at: Vector3) -> void: _today.house_damage += damage)
	player.progress.coins_changed.connect(func(_coins: int, change: int) -> void: _today.coins += maxi(change, 0))


func accuracy() -> float:
	return float(hits) / shots if shots > 0 else 0.0


## Call it before the house is repaired.
func note_dawn() -> void:
	dawns.append(house.health.current / house.health.max_health)
	var report := _today
	_today = _new_report()
	dawned.emit(report)


## What he gets for a monster, whoever or whatever killed it.
func reward(monster: MonsterConfig) -> void:
	kills += 1
	_today.kills += 1
	player.progress.add_coins(monster.coins)
	player.progress.add_xp(monster.xp)


## The parts of the grade, the total and what she says about it.
func grade() -> Dictionary:
	var for_accuracy := config.accuracy_points * minf(accuracy() / config.full_accuracy, 1.0)
	var share := 1.0
	if not dawns.is_empty():
		share = dawns.reduce(func(sum: float, dawn: float) -> float: return sum + dawn, 0.0) / dawns.size()
	var for_house := config.house_points * share
	var for_life := maxf(config.life_points - deaths * config.points_per_death, 0.0)
	var for_pages := config.points_per_page * dens.pages().size()
	var total := mini(roundi(for_accuracy + for_house + for_life) + for_pages, config.most_points)
	return {"accuracy": roundi(for_accuracy), "house": roundi(for_house), "life": roundi(for_life), "pages": for_pages,
			"total": total, "words": words_for(total), "claps": total > config.excellent_above}


func words_for(total: int) -> String:
	if total > config.excellent_above:
		return config.excellent
	return config.good if total >= config.good_from else config.passed


func save_key() -> String:
	return "exam"


func to_save() -> Dictionary:
	return {"shots": shots, "hits": hits, "headshots": headshots, "kills": kills, "deaths": deaths, "dawns": dawns.duplicate()}


func from_save(data: Dictionary) -> void:
	shots = int(data.shots)
	hits = int(data.hits)
	headshots = int(data.headshots)
	kills = int(data.kills)
	deaths = int(data.deaths)
	dawns.assign(data.dawns)


func _on_shot(hit_a_body: bool) -> void:
	shots += 1
	_today.shots += 1
	if hit_a_body:
		hits += 1
		_today.hits += 1


func _on_hit(hit: Hit) -> void:
	if hit.headshot:
		headshots += 1
		_today.headshots += 1


func _on_monster_died(monster: Monster) -> void:
	reward(monster.config)


func _new_report() -> Dictionary:
	return {"kills": 0, "shots": 0, "hits": 0, "headshots": 0, "house_damage": 0.0, "coins": 0}
