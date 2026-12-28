class_name LevelBar
extends HealthBar
## Alex's level, and how far he is to the next.

@export var player: Player


func _is_ready() -> bool:
	return player != null


func _share() -> float:
	var needed := player.progress.xp_needed()
	return float(player.progress.xp) / needed if needed > 0 else 1.0


func _words() -> String:
	var needed := player.progress.xp_needed()
	return "Level %d   %d / %d XP" % [player.progress.level, player.progress.xp, needed] if needed > 0 \
			else "Level %d   the highest" % player.progress.level


func _flashes() -> bool:
	return false
