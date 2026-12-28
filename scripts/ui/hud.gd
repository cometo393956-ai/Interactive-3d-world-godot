extends CanvasLayer
## FPS counter and control hints.

const UPDATE_INTERVAL := 0.25

var _elapsed := 0.0
var _frames := 0

@onready var _fps: Label = $Fps


func _process(delta: float) -> void:
	_elapsed += delta
	_frames += 1
	if _elapsed < UPDATE_INTERVAL:
		return
	var size := get_window().size
	_fps.text = "%d FPS   %.1f ms   %d x %d" % [
		roundi(_frames / _elapsed), 1000.0 * _elapsed / _frames, size.x, size.y]
	_elapsed = 0.0
	_frames = 0
