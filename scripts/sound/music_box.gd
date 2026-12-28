class_name MusicBox
extends Node
## Plays one long piece over and over, and fades from one to the next.

const SILENT := -60.0

@export_dir var folder := "res://assets/sounds/music"
@export var bus := &"Music"
## What it plays from the beginning.
@export var piece := ""

## Decibels added to whatever plays.
var gain := 0.0

var _players: Array[AudioStreamPlayer] = []
# Piece -> 0 silent, 1 full.
var _shares: Dictionary[AudioStreamPlayer, float] = {}
var _now: AudioStreamPlayer


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var first := piece
	piece = ""
	change_to(first)


## An empty name brings silence.
func change_to(next: String) -> void:
	if next == piece:
		return
	piece = next
	_now = null
	if next == "":
		return
	for player in _players:
		if player.name == next:
			_now = player
			return
	var stream: AudioStreamOggVorbis = load("%s/%s.ogg" % [folder, next])
	stream.loop = true
	_now = AudioStreamPlayer.new()
	_now.name = next
	_now.stream = stream
	_now.bus = bus
	_now.volume_db = SILENT
	_players.append(_now)
	_shares[_now] = 0.0
	add_child(_now)


func _process(delta: float) -> void:
	for player in _players:
		var share := move_toward(_shares[player], 1.0 if player == _now else 0.0, delta / Sounds.config.fade_time)
		_shares[player] = share
		if share <= 0.0:
			player.stop()
			continue
		if Sounds.is_mute:
			continue
		if not player.playing:
			player.play()
		player.volume_db = linear_to_db(maxf(share, 0.001)) + Sounds.config.music_volumes.get(String(player.name), 0.0) + gain
