extends Control
## Snowflakes that drift over the picture behind the menu.

const COUNT := 170
const FALL := Vector2(35.0, 120.0)
const DRIFT := 26.0
const SIZES := Vector2(1.0, 4.2)

var _time := 0.0
# x and y as shares of the screen, z how close it is.
var _flakes: Array[Vector3] = []


func _ready() -> void:
	for i in COUNT:
		_flakes.append(Vector3(randf(), randf(), pow(randf(), 2.0)))


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for i in COUNT:
		var flake := _flakes[i]
		var y := fposmod(flake.y * size.y + _time * lerpf(FALL.x, FALL.y, flake.z), size.y + 20.0) - 10.0
		var x := fposmod(flake.x * size.x + sin(_time * 0.6 + i) * DRIFT + _time * 14.0 * flake.z, size.x + 20.0) - 10.0
		draw_circle(Vector2(x, y), lerpf(SIZES.x, SIZES.y, flake.z), Color(0.85, 0.93, 1.0, lerpf(0.5, 0.75, flake.z)), true, -1.0, true)
