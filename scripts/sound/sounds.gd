class_name Sounds
extends Node
## Plays every short sound of the game: Sounds.play() for what is heard
## everywhere, Sounds.play_at() for what happens at a place in the world.
## It also gives all buttons their click.

const FOLDER := "res://assets/sounds/"
const KINDS: Array[String] = ["animals", "guns", "hits", "player", "ui", "voices", "world"]
const BUS := &"Sound"
# At this share of its reach a sound has its full strength.
const FULL_SHARE := 0.13

static var config: SoundConfig = preload("res://data/config/sounds.tres")
## Nothing is really played without a screen. The tests run many times faster
## than real time there, and the engine's sound thread cannot keep up: it
## frees what is still being mixed.
static var is_mute := DisplayServer.get_name() == "headless"
static var _desk: Sounds
# Name -> its recordings.
static var _table: Dictionary[String, Array] = {}
# Name -> when it was played last, in milliseconds.
static var _played: Dictionary[String, int] = {}

var _players: Array[AudioStreamPlayer] = []
var _world_players: Array[AudioStreamPlayer3D] = []
var _next := 0
var _next_world := 0


## Makes the desk that plays them, once per game.
static func start() -> void:
	if is_instance_valid(_desk):
		return
	_desk = Sounds.new()
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_desk)


static func play(sound: String, volume := 0.0) -> void:
	if not _may_play(sound):
		return
	var player := _desk._players[_desk._next]
	_desk._next = (_desk._next + 1) % _desk._players.size()
	player.stream = pick(sound)
	player.volume_db = volume_of(sound) + volume
	player.pitch_scale = 1.0 if sound.begins_with("ui/") else any_pitch()
	player.play()


static func play_at(sound: String, at: Vector3, volume := 0.0) -> void:
	if not _may_play(sound):
		return
	var player := _desk._world_players[_desk._next_world]
	_desk._next_world = (_desk._next_world + 1) % _desk._world_players.size()
	player.global_position = at
	player.stream = pick(sound)
	player.volume_db = volume_of(sound) + volume
	player.pitch_scale = any_pitch()
	set_reach(player, config.reaches.get(sound, config.reach))
	player.play()


static func has(sound: String) -> bool:
	_load_all()
	return _table.has(sound)


## One of the recordings of a sound.
static func pick(sound: String) -> AudioStream:
	_load_all()
	return _table[sound].pick_random()


static func volume_of(sound: String) -> float:
	return config.volumes.get(sound, config.volumes.get(sound.get_slice("/", 0), 0.0))


static func any_pitch() -> float:
	return randf_range(1.0 - config.pitch_spread, 1.0 + config.pitch_spread)


static func set_reach(player: AudioStreamPlayer3D, reach: float) -> void:
	player.max_distance = reach
	player.unit_size = reach * FULL_SHARE


static func _may_play(sound: String) -> bool:
	start()
	if not has(sound):
		push_error("There is no sound called " + sound)
		return false
	var now := Time.get_ticks_msec()
	if not _desk.is_node_ready() or now - _played.get(sound, -1000) < config.least_gap * 1000.0:
		return false
	_played[sound] = now
	return not is_mute


## Everything is loaded at once, so no sound holds up the game later.
static func _load_all() -> void:
	if not _table.is_empty():
		return
	for kind in KINDS:
		for file in ResourceLoader.list_directory(FOLDER + kind):
			if file.get_extension() != "ogg":
				continue
			var words := file.get_basename().rsplit("_", true, 1)
			var is_numbered := words.size() == 2 and words[1].is_valid_int()
			var sound := kind + "/" + (words[0] if is_numbered else file.get_basename())
			_table.get_or_add(sound, []).append(load(FOLDER + kind + "/" + file))


func _ready() -> void:
	name = "Sounds"
	process_mode = PROCESS_MODE_ALWAYS
	_load_all()
	for i in config.players:
		var player := AudioStreamPlayer.new()
		player.bus = BUS
		_players.append(player)
		add_child(player)
	for i in config.world_players:
		var player := AudioStreamPlayer3D.new()
		player.bus = BUS
		player.process_mode = PROCESS_MODE_PAUSABLE
		_world_players.append(player)
		add_child(player)
	get_tree().node_added.connect(_give_click)
	for button in get_tree().root.find_children("*", "BaseButton", true, false):
		_give_click(button)


func _give_click(node: Node) -> void:
	var button := node as BaseButton
	if button != null and not button.pressed.is_connected(_click):
		button.pressed.connect(_click)
		button.mouse_entered.connect(func() -> void:
			if not button.disabled:
				play("ui/hover"))


func _click() -> void:
	play("ui/click")
