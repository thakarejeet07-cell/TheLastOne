class_name Sfx
extends RefCounted
## All sound and music in one place. Any script can call:  Sfx.play("shot")
## It keeps a small pool of speakers (AudioStreamPlayers) and reuses them, so no new nodes pile up.

const SOUNDS := {
	"shot": preload("res://audio/sfx/shot.wav"),
	"empty": preload("res://audio/sfx/empty.wav"),
	"reload": preload("res://audio/sfx/reload.wav"),
	"hit": preload("res://audio/sfx/hit.wav"),
	"growl1": preload("res://audio/sfx/growl1.wav"),
	"growl2": preload("res://audio/sfx/growl2.wav"),
	"growl3": preload("res://audio/sfx/growl3.wav"),
	"roar": preload("res://audio/sfx/roar.wav"),
	"zdie": preload("res://audio/sfx/zdie.wav"),
	"hurt": preload("res://audio/sfx/hurt.wav"),
	"step": preload("res://audio/sfx/step.wav"),
	"pickup": preload("res://audio/sfx/pickup.wav"),
	"ui_click": preload("res://audio/sfx/ui_click.wav"),
	"ui_move": preload("res://audio/sfx/ui_move.wav"),
	"type": preload("res://audio/sfx/type.wav"),
	"phone": preload("res://audio/sfx/phone.wav"),
	"wave": preload("res://audio/sfx/wave.wav"),
	"victory": preload("res://audio/sfx/victory.wav"),
	"death": preload("res://audio/sfx/death.wav"),
}
const MUSIC := preload("res://audio/music/ambient.wav")
const POOL_SIZE := 12
const SETTINGS_FILE := "user://settings.cfg"

static var _pool: Array[AudioStreamPlayer] = []
static var _music: AudioStreamPlayer
static var _next := 0
static var _ready := false
static var _volumes := {"master": 0.8, "music": 0.5, "sfx": 0.8}


# Call once near the start of a scene. Safe to call many times.
static func init() -> void:
	if _ready and is_instance_valid(_music):
		return
	_ready = true
	_load_settings()
	_make_bus("Music")
	_make_bus("SFX")
	_apply_volumes()

	var root := (Engine.get_main_loop() as SceneTree).root
	_pool.clear()
	for i in POOL_SIZE:
		var speaker := AudioStreamPlayer.new()
		speaker.bus = "SFX"
		speaker.process_mode = Node.PROCESS_MODE_ALWAYS # UI sounds must work while paused
		root.add_child.call_deferred(speaker) # deferred: the root may be busy right now
		_pool.append(speaker)

	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.process_mode = Node.PROCESS_MODE_ALWAYS
	var loop: AudioStreamWAV = MUSIC
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	_music.stream = loop
	root.add_child.call_deferred(_music)


static func play(sound: String, volume_db := 0.0, pitch := 1.0, jitter := 0.0) -> void:
	if _pool.is_empty():
		return
	var speaker: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % _pool.size() # round robin: the oldest sound gets replaced
	if not is_instance_valid(speaker) or not speaker.is_inside_tree():
		return
	speaker.stream = SOUNDS[sound]
	speaker.volume_db = volume_db
	speaker.pitch_scale = pitch + randf_range(-jitter, jitter)
	speaker.play()


# Like play(), but quieter when far from Jeet (so far-away zombies are faint).
static func play_at(sound: String, pos: Vector2, volume_db := 0.0, pitch := 1.0, jitter := 0.0) -> void:
	var player := (Engine.get_main_loop() as SceneTree).get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var loudness := 1.0 - player.global_position.distance_to(pos) / 260.0
	if loudness < 0.05:
		return # too far to hear
	play(sound, volume_db + linear_to_db(loudness), pitch, jitter)


static func play_music() -> void:
	if _music and _music.is_inside_tree() and not _music.playing:
		_music.play()


# ---------- volume settings (the sliders use these) ----------

static func get_volume(key: String) -> float:
	return _volumes[key]


static func set_volume(key: String, value: float) -> void:
	_volumes[key] = clampf(value, 0.0, 1.0)
	_apply_volumes()


static func save_settings() -> void:
	var file := ConfigFile.new()
	for key in _volumes:
		file.set_value("volume", key, _volumes[key])
	file.save(SETTINGS_FILE)


static func _load_settings() -> void:
	var file := ConfigFile.new()
	if file.load(SETTINGS_FILE) != OK:
		return
	for key in _volumes:
		_volumes[key] = float(file.get_value("volume", key, _volumes[key]))


static func _apply_volumes() -> void:
	_set_bus("Master", _volumes["master"])
	_set_bus("Music", _volumes["music"])
	_set_bus("SFX", _volumes["sfx"])


static func _set_bus(bus_name: String, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, linear <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.001)))


static func _make_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, "Master")
