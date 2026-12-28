class_name TrapLook
extends Node3D
## How a trap looks when it is ready and when it goes off: spikes shoot up,
## or a rune bursts into frost.

const UP_TIME := 0.07
const DOWN_TIME := 0.7

## Moves up when the trap goes off. Empty for a rune.
@export var spikes: Node3D
@export var spike_height := 0.75
@export var glow: MeshInstance3D
@export var light: OmniLight3D
@export var burst: CPUParticles3D
@export var sound: AudioStreamPlayer3D


func show_ready(is_ready: bool) -> void:
	if glow != null:
		glow.visible = is_ready
	if light != null:
		light.visible = is_ready


func go_off() -> void:
	if burst != null:
		burst.restart()
	if sound != null:
		sound.play()
	if spikes != null:
		var move := create_tween()
		move.tween_property(spikes, "position:y", spike_height, UP_TIME)
		move.tween_interval(0.5)
		move.tween_property(spikes, "position:y", 0.0, DOWN_TIME)
	if light != null:
		var flash := create_tween()
		flash.tween_property(light, "light_energy", light.light_energy * 6.0, 0.05)
		flash.tween_property(light, "light_energy", light.light_energy, 0.6)
		flash.tween_callback(show_ready.bind(false))
