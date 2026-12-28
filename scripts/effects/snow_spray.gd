class_name SnowSpray
extends Node3D
## Snow thrown up by feet: fine puffs that hang and clumps that fall back.

const EMIT := GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY

## Everything thrown up so far.
var total := 0

@onready var _puffs: GPUParticles3D = $Puffs
@onready var _clumps: GPUParticles3D = $Clumps


## One step. away: against the way he moves. strength: 1 is a hard run.
func kick(at: Vector3, away: Vector3, puffs: int, clumps: int, strength: float) -> void:
	for i in puffs:
		var side := _ring() * randf_range(0.1, 0.5) * strength
		_emit(_puffs, at + _ring() * 0.08, side + away * 0.5 * strength + Vector3.UP * randf_range(0.15, 0.7) * strength)
	for i in clumps:
		var throw := away * randf_range(0.6, 2.4) + _ring() * randf_range(0.2, 0.9) + Vector3.UP * randf_range(1.0, 2.8)
		_emit(_clumps, at + _ring() * 0.09, throw * lerpf(0.5, 1.0, strength))


## A landing: a ring of snow in every direction.
func burst(at: Vector3, puffs: int, clumps: int, strength: float) -> void:
	for i in puffs:
		var out := _ring()
		_emit(_puffs, at + out * randf_range(0.1, 0.3), (out * randf_range(0.8, 2.2) + Vector3.UP * randf_range(0.2, 1.1)) * strength)
	for i in clumps:
		var out := _ring()
		_emit(_clumps, at + out * randf_range(0.1, 0.3), (out * randf_range(0.7, 2.6) + Vector3.UP * randf_range(1.2, 3.4)) * sqrt(strength))


func _emit(particles: GPUParticles3D, at: Vector3, velocity: Vector3) -> void:
	total += 1
	particles.emit_particle(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.05), velocity, Color.WHITE, Color.WHITE, EMIT)


func _ring() -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
