class_name Study
extends Node3D
## The ending in Miss Lucy's study: she grades Alex, he leaves the room, and
## Julie is waiting for him in the hall. Any key or click goes on faster.

signal finished

const FADE_TIME := 1.2
const COUNT_TIME := 0.9
const LINE_PAUSE := 0.35
# The door is modelled with its hinge at its origin.
const HINGE := Vector3(4.3, 0.0, -1.0)
const SHUT := PI * 0.5
const OPEN := PI * 0.97

@export_group("Lines")
@export var welcome: Array[String] = []
@export var farewell := ""
@export var julie: Array[String] = []

## Where the ending has come to, for the tests.
var step := ""

var _is_hurried := false
var _grade := {}

@onready var _camera: Camera3D = $Camera
@onready var _views: Node3D = $Views
@onready var _lucy: Actor = $Lucy
@onready var _alex: Actor = $Alex
@onready var _julie: Actor = $Julie
@onready var _door: Node3D = $Room.find_child("door")
@onready var _shade: ColorRect = $Screen/Shade
@onready var _words: Label = $Screen/Words
@onready var _sheet: Control = $Screen/Sheet
@onready var _points: VBoxContainer = $Screen/Sheet/Box/Points
@onready var _total: Label = $Screen/Sheet/Box/Total


func _ready() -> void:
	Settings.apply()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_grade = Game.result
	if _grade.is_empty(): # Opened by itself.
		_grade = {"accuracy": 52, "house": 19, "life": 20, "total": 91, "words": "Excellent!", "claps": true}
	_door.position = HINGE
	_door.rotation.y = SHUT
	_sheet.modulate.a = 0.0
	_words.text = ""
	_shade.color.a = 1.0
	_play()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and (event is InputEventKey or event is InputEventMouseButton):
		_is_hurried = true


func _play() -> void:
	await _in_the_study()
	await _in_the_hall()
	step = "over"
	finished.emit()
	Game.to_menu()


func _in_the_study() -> void:
	step = "study"
	_look_from("Room", "Desk", 9.0)
	_lucy.play(&"Write")
	_alex.play(&"Stand")
	await _fade(0.0)
	for line in welcome:
		await _say(line)
	step = "grade"
	_look_from("Desk", "Lucy", 6.0)
	create_tween().tween_property(_sheet, "modulate:a", 1.0, 0.5)
	await _write_points("Accuracy", _grade.accuracy, 60)
	await _write_points("Health of the house", _grade.house, 20)
	await _write_points("Staying alive", _grade.life, 20)
	if int(_grade.get("pages", 0)) > 0:
		await _write_points("Lost pages", _grade.pages, 5)
	_total.text = "%d / 100" % _grade.total
	_lucy.play(&"Clap" if _grade.claps else &"Talk")
	await _say(_grade.words, 3.4)
	create_tween().tween_property(_sheet, "modulate:a", 0.0, 0.5)
	_lucy.play(&"Talk")
	_look_from("Leave", "Leave", 1.0)
	await _say(farewell)
	_words.text = ""
	step = "leaves"
	await _alex.walk_to($Marks/InFrontOfDoor.global_position)
	create_tween().tween_property(_door, "rotation:y", OPEN, 0.9).set_trans(Tween.TRANS_SINE)
	await _wait(0.5)
	await _alex.walk_to($Marks/Door.global_position)
	await _fade(1.0)


func _in_the_hall() -> void:
	step = "hall"
	_look_from("Hall", "Hug", 7.0)
	_alex.global_transform = $Marks/HallAlex.global_transform
	_julie.global_transform = $Marks/HallJulie.global_transform
	_alex.play(&"Stand")
	await _fade(0.0)
	_say_now(julie[0])
	await _julie.walk_to($Marks/Hug.global_position, true)
	step = "hug"
	_julie.play(&"Hug")
	_alex.play(&"HugBack")
	for line in julie.slice(1):
		await _say(line)
	await _wait(1.0)
	_words.text = ""
	await _fade(1.0)


## Moves the camera slowly from one view to another.
func _look_from(start: String, end: String, seconds: float) -> void:
	var from: Node3D = _views.get_node(start)
	var to: Node3D = _views.get_node(end)
	_camera.global_transform = from.global_transform
	create_tween().tween_property(_camera, "global_transform", to.global_transform, seconds) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _write_points(title: String, points: int, most: int) -> void:
	var row := HBoxContainer.new()
	var name_label := UiKit.label(title, 28, Color(0.16, 0.12, 0.22))
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var number := UiKit.label("", 28, Color(0.16, 0.12, 0.22))
	row.add_child(name_label)
	row.add_child(number)
	_points.add_child(row)
	var count := create_tween()
	count.tween_method(func(share: float) -> void: number.text = "%d / %d" % [roundi(points * share), most],
			0.0, 1.0, 0.1 if _is_hurried else COUNT_TIME)
	await count.finished
	await _wait(LINE_PAUSE)


## Shows a line for as long as it takes to read.
func _say(line: String, seconds := 0.0) -> void:
	_say_now(line)
	await _wait(seconds if seconds > 0.0 else 1.6 + line.length() * 0.055)


func _say_now(line: String) -> void:
	_words.text = line


func _wait(seconds: float) -> void:
	_is_hurried = false
	var left := seconds
	while left > 0.0 and not _is_hurried:
		await get_tree().process_frame
		left -= get_process_delta_time()


func _fade(to: float) -> void:
	var fade := create_tween()
	fade.tween_property(_shade, "color:a", to, FADE_TIME)
	await fade.finished
