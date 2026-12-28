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

var _jump_queued := false
var _reload_queued := false
var _dodge_queued := false
var _interact_queued := false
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


func add_look(pixels: Vector2) -> void:
	_look += pixels


## Look movement since the last call.
func take_look() -> Vector2:
	var look := _look
	_look = Vector2.ZERO
	return look
