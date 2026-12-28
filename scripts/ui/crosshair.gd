class_name Crosshair
extends Control
## Aim point, hit markers and reload ring, drawn in the middle of the screen.

const HIT_COLOR := Color(1, 1, 1)
const HEADSHOT_COLOR := Color(1, 0.8, 0.2)
const STEALTH_COLOR := Color(0.72, 0.5, 1)
const CRITICAL_COLOR := Color(1, 0.55, 0.05)
const KILL_COLOR := Color(1, 0.25, 0.15)
const EMBER := Color(1, 0.62, 0.25)
const SHADOW := Color(0.05, 0.07, 0.12, 0.85)
const AIM_GAP := 11.0
const HIT_TIME := 0.18
const HEADSHOT_TIME := 0.28
const KILL_TIME := 0.45

var player: Player

var _marker_color := HIT_COLOR
var _marker_size := 1.0
var _marker_time := 1.0
var _marker_left := 0.0
var _spread := 0.0


func setup(for_player: Player) -> void:
	player = for_player
	player.gun.shot_done.connect(func(_hit: bool) -> void: _spread = 1.0)
	player.gun.hit_landed.connect(_on_hit)
	player.gun.kill_landed.connect(func(_hit: Hit) -> void: _show_marker(KILL_COLOR, 1.6, KILL_TIME))


func _process(delta: float) -> void:
	_marker_left = maxf(_marker_left - delta, 0.0)
	_spread *= exp(-12.0 * delta)
	queue_redraw()


func _on_hit(hit: Hit) -> void:
	if hit.critical or hit.weak:
		_show_marker(CRITICAL_COLOR, 1.8, KILL_TIME)
	elif hit.stealth:
		_show_marker(STEALTH_COLOR, 1.3 if hit.headshot else 1.0, HEADSHOT_TIME)
	elif hit.headshot:
		_show_marker(HEADSHOT_COLOR, 1.3, HEADSHOT_TIME)
	else:
		_show_marker(HIT_COLOR, 1.0, HIT_TIME)


func _show_marker(color: Color, marker_size: float, time: float) -> void:
	_marker_color = color
	_marker_size = marker_size
	_marker_time = time
	_marker_left = time


func _draw() -> void:
	if player == null:
		return
	var center := size * 0.5
	var aim := player.aim_blend()
	draw_circle(center, 4.0, Color(SHADOW, lerpf(0.45, 0.85, aim)), true, -1.0, true)
	draw_circle(center, 2.2, Color(1, 1, 1, lerpf(0.45, 1.0, aim)), true, -1.0, true)
	var gap := lerpf(_hip_gap(), AIM_GAP, aim) + _spread * 12.0
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
		_line(center + side * gap, center + side * (gap + 9.0), Color(1, 1, 1, lerpf(0.75, 1.0, aim)), 2.0)

	if player.gun.is_reloading():
		var turn := player.gun.reload_progress() * TAU
		draw_arc(center, 32.0, 0.0, TAU, 48, SHADOW, 5.0, true)
		draw_arc(center, 32.0, -PI * 0.5, -PI * 0.5 + turn, 48, EMBER, 4.0, true)

	if _marker_left > 0.0:
		var age := 1.0 - _marker_left / _marker_time
		var color := Color(_marker_color, 1.0 - age * age)
		var inner := lerpf(12.0, 7.0, minf(age * 4.0, 1.0)) * _marker_size
		for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_line(center + corner * inner, center + corner * (inner + 9.0 * _marker_size), color, 3.0)


## The lines stand where the widest hip shots can land.
func _hip_gap() -> float:
	var spread := tan(deg_to_rad(player.gun.config.hip_spread))
	return size.y * 0.5 * spread / tan(deg_to_rad(player.config.field_of_view) * 0.5)


func _line(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	draw_line(from, to, Color(SHADOW, SHADOW.a * color.a), width + 3.0, true)
	draw_line(from, to, color, width, true)
