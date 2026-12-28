class_name PrizeStand
extends Node3D
## A stone with a gun on it. It can be taken once its guard is dead.

const CHECK := 0.3

@export var turn_speed := 0.6

var _keeper: Dens
var _den: Den
var _gun: GunConfig
var _left := 0.0

@onready var _use: Interactable = $Use
@onready var _shown: Node3D = $Gun


func setup(keeper: Dens, den: Den, gun: GunConfig) -> void:
	_keeper = keeper
	_den = den
	_gun = gun


func _ready() -> void:
	if _keeper.player.bag.has_gun(_gun):
		_shown.hide()
		$Glow.hide()
		set_process(false)
		return
	_use.used.connect(_take)


func _process(delta: float) -> void:
	_shown.rotation.y += turn_speed * delta
	_left -= delta
	if _left > 0.0:
		return
	_left = CHECK
	var guard: DenMonster = null
	for monster in _den.guards:
		if monster.config.is_boss:
			guard = monster
	_use.is_usable = guard == null
	_use.prompt = "Take the %s" % _gun.display_name if guard == null else "The %s guards it" % guard.config.display_name


func _take() -> void:
	_keeper.player.bag.add_gun(_gun)
	_keeper.player.bag.add(&"crystals", _keeper.config.prize_crystals)
	_keeper.tell("You have the %s! Press %d" % [_gun.display_name, _keeper.player.bag.owned_guns().find(_gun) + 1])
	_use.prompt = ""
	Sounds.play("ui/task")
	_shown.hide()
	$Glow.hide()
	set_process(false)
