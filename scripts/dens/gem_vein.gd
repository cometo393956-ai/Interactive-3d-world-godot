class_name GemVein
extends Node3D
## Gems in the rock. Alex mines them, and after some days they grow back.

const GEM := &"gem"
const PICK_PAUSE := 0.6

var _keeper: Dens
var _key := ""
var _left := 0.0

@onready var _use: Interactable = $Use
@onready var _gems: Node3D = $Gems


func setup(keeper: Dens, key: String) -> void:
	_keeper = keeper
	_key = key


func _ready() -> void:
	if _keeper.is_mined(_key):
		_gems.hide()
		$Glow.hide()
		return
	_use.prompt = "Mine the gems"
	_use.used.connect(_begin)


func _physics_process(delta: float) -> void:
	if _left <= 0.0:
		return
	if fposmod(_left, PICK_PAUSE) < delta:
		Sounds.play_at("world/mine", global_position)
	_left -= delta
	var player := _keeper.player
	if player.is_dead() or _use.distance_from(player.global_position) == INF:
		_left = 0.0
		_use.is_usable = true
		_use.prompt = "Mine the gems"
	elif _left <= 0.0:
		_finish()


func _begin() -> void:
	_left = _keeper.config.mine_time
	_use.is_usable = false
	_use.prompt = "Mining..."
	$Dust.restart()


func _finish() -> void:
	_use.prompt = ""
	_keeper.note(_key)
	var share := _keeper.config.gems_per_vein
	_keeper.player.bag.add(GEM, randi_range(share.x, share.y))
	_gems.hide()
	$Glow.hide()
	$Dust.restart()
	Sounds.play_at("world/gem", global_position)
