extends CanvasLayer
## FPS counter, clock, control hints, ammo and crosshair.

const UPDATE_INTERVAL := 0.25

@export var player: Player
@export var clock: GameClock

var _elapsed := 0.0
var _frames := 0

@onready var _fps: Label = $Fps
@onready var _ammo: Label = $Ammo
@onready var _clock: Label = $Clock


func _ready() -> void:
	$Crosshair.setup(player)
	player.gun.ammo_changed.connect(_show_ammo)
	player.gun.reload_started.connect(func() -> void: _ammo.text = "Reloading")
	_show_ammo(player.gun.ammo)


func _show_ammo(ammo: int) -> void:
	_ammo.text = "%s   %d / %d" % [player.gun.config.display_name, ammo, player.gun.config.magazine_size]


func _process(delta: float) -> void:
	_clock.text = clock.clock_text()
	_elapsed += delta
	_frames += 1
	if _elapsed < UPDATE_INTERVAL:
		return
	var size := get_window().size
	_fps.text = "%d FPS   %.1f ms   %d x %d" % [
		roundi(_frames / _elapsed), 1000.0 * _elapsed / _frames, size.x, size.y]
	_elapsed = 0.0
	_frames = 0
