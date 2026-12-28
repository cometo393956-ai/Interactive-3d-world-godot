class_name LostPage
extends Node3D
## One of the five lost pages. It glows a little, so that it can be found.

var _keeper: Dens
var _number := 0
var _life := 0.0

@onready var _sheet: Node3D = $Sheet


func setup(keeper: Dens, number: int) -> void:
	_keeper = keeper
	_number = number


func _ready() -> void:
	$Use.prompt = "Read the lost page"
	$Use.used.connect(func() -> void:
		_keeper.take_page(_number)
		queue_free())


func _process(delta: float) -> void:
	_life += delta
	_sheet.position.y = 0.95 + 0.06 * sin(_life * 1.6)
	_sheet.rotation.y += delta * 0.5
