class_name Chest
extends Node3D
## A chest with coins. It can be opened once.

const LID_OPEN := deg_to_rad(-105.0)
const OPEN_TIME := 0.7

var _keeper: Dens
var _key := ""
var _coins := 0

@onready var _use: Interactable = $Use
@onready var _lid: Node3D = $Model.find_child("treasure_chest_lid")


func setup(keeper: Dens, key: String, coins: int) -> void:
	_keeper = keeper
	_key = key
	_coins = coins


func _ready() -> void:
	if _keeper.is_noted(_key):
		_lid.rotation.x = LID_OPEN
		return
	_use.prompt = "Open the chest"
	_use.used.connect(_open)


func _open() -> void:
	_use.prompt = ""
	_keeper.note(_key)
	_keeper.player.progress.add_coins(_coins)
	_keeper.tell("You found %d coins" % _coins)
	$Shine.restart()
	Sounds.play_at("world/chest", global_position)
	create_tween().tween_property(_lid, "rotation:x", LID_OPEN, OPEN_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
