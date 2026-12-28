class_name HealthBar
extends ProgressBar
## A named bar that follows a Health and flashes when it drops.

const FLASH_TIME := 0.35

@export var title := ""
@export var color := Color(0.8, 0.25, 0.2)

var health: Health

var _flash := 0.0
var _fill := StyleBoxFlat.new()


func _ready() -> void:
	_fill.set_corner_radius_all(4)
	add_theme_stylebox_override("fill", _fill)


func _process(delta: float) -> void:
	if not _is_ready():
		return
	var share := _share()
	if share < value and _flashes():
		_flash = FLASH_TIME
	_flash = maxf(_flash - delta, 0.0)
	value = share
	_fill.bg_color = color.lerp(Color.WHITE, _flash / FLASH_TIME * 0.7)
	$Text.text = _words()


func _is_ready() -> bool:
	return health != null


func _share() -> float:
	return health.current / health.max_health


func _words() -> String:
	return "%s   %d" % [title, ceili(health.current)] if not health.is_dead() else "%s   -" % title


func _flashes() -> bool:
	return true
