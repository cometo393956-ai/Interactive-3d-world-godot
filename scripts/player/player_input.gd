class_name PlayerInput
extends Node
## What the player wants to do, with no knowledge of any device.
## Game logic reads only this. Each device (keyboard, touch, test script)
## is a subclass that fills it in.

## x = right, y = forward, length 0..1
var move := Vector2.ZERO
var sprint := false
var crouch := false
## Held down
var aim := false
var fire := false
## Set while he holds a trap: the trigger puts it down instead of firing.
var places := false

var _jump_queued := false
var _reload_queued := false
var _dodge_queued := false
var _interact_queued := false
var _gun_choice := 0
var _food_queued := false
var _potion_queued := false
var _trap_queued := false
var _place_queued := false
var _look := Vector2.ZERO


func queue_jump() -> void:
	_jump_queued = true


## True once per press.
func take_jump() -> bool:
	var queued := _jump_queued
	_jump_queued = false
	return queued


func queue_reload() -> void:
	_reload_queued = true


## True once per press.
func take_reload() -> bool:
	var queued := _reload_queued
	_reload_queued = false
	return queued


func queue_dodge() -> void:
	_dodge_queued = true


## True once per press.
func take_dodge() -> bool:
	var queued := _dodge_queued
	_dodge_queued = false
	return queued


func queue_interact() -> void:
	_interact_queued = true


## True once per press.
func take_interact() -> bool:
	var queued := _interact_queued
	_interact_queued = false
	return queued


## 1 is the first gun he owns, -1 the one before this, -2 the one after.
func queue_gun(choice: int) -> void:
	_gun_choice = choice


## 0 when he does not want another gun.
func take_gun_choice() -> int:
	var choice := _gun_choice
	_gun_choice = 0
	return choice


func queue_food() -> void:
	_food_queued = true


## True once per press.
func take_food() -> bool:
	var queued := _food_queued
	_food_queued = false
	return queued


func queue_potion() -> void:
	_potion_queued = true


## True once per press.
func take_potion() -> bool:
	var queued := _potion_queued
	_potion_queued = false
	return queued


func queue_trap() -> void:
	_trap_queued = true


## True once per press.
func take_trap() -> bool:
	var queued := _trap_queued
	_trap_queued = false
	return queued


func queue_place() -> void:
	_place_queued = true


## True once per press.
func take_place() -> bool:
	var queued := _place_queued
	_place_queued = false
	return queued


func add_look(pixels: Vector2) -> void:
	_look += pixels


## Look movement since the last call.
func take_look() -> Vector2:
	var look := _look
	_look = Vector2.ZERO
	return look
