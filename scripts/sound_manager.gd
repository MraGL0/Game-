# Звуковой менеджер: единый для меню и игры.
extends Node

const SFX_PATHS := {
	"click": "res://assets/click.wav",
	"eat_apple": "res://sounds/eat_apple.wav",
	"eat_special": "res://sounds/eat_special.wav",
	"eat_bad": "res://sounds/eat_bad.wav",
	"eat_map": "res://sounds/eat_map.wav",
	"death": "res://sounds/death.wav",
	"level_up": "res://sounds/level_up.wav",
	"countdown": "res://sounds/countdown.wav",
	"pause_open": "res://sounds/pause_open.wav",
	"resume": "res://sounds/resume.wav",
}
const MUSIC_PATHS := {
	"music_menu": "res://assets/background_music.mp3",
	"music_game": "res://sounds/music_game.ogg",
}
const SETTINGS_PATH := "user://sound.save"
const POOL_SIZE := 6

var music_on := true
var sfx_on := true
var volume := 1.0

var _sfx: Dictionary = {}
var _music_streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer
var _current_music := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	for key in SFX_PATHS:
		if ResourceLoader.exists(SFX_PATHS[key]):
			_sfx[key] = load(SFX_PATHS[key])
	for key in MUSIC_PATHS:
		if ResourceLoader.exists(MUSIC_PATHS[key]):
			var s: AudioStream = load(MUSIC_PATHS[key])
			if s is AudioStreamOggVorbis:
				s.loop = true
			elif s is AudioStreamWAV:
				s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			elif s is AudioStreamMP3:
				s.loop = true
			_music_streams[key] = s
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	add_child(_music)
	_apply_volume()

# --- эффекты ---

func play(sound_name: String) -> void:
	if not sfx_on or not _sfx.has(sound_name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _sfx[sound_name]
			p.play()
			return
	_players[0].stream = _sfx[sound_name]
	_players[0].play()

# Совместимость со старым вызовом меню
func play_click() -> void:
	play("click")

# --- музыка ---

func play_music(music_name: String) -> void:
	if not music_on or not _music_streams.has(music_name):
		return
	if _current_music == music_name and _music.playing:
		return
	_current_music = music_name
	_music.stream = _music_streams[music_name]
	_music.play()

# Совместимость со старым вызовом меню
func play_menu_music() -> void:
	play_music("music_menu")

func stop_music() -> void:
	_current_music = ""
	_music.stop()

# --- настройки ---

func set_music_enabled(on: bool) -> void:
	music_on = on
	_save_settings()
	if on:
		play_music(_current_music if _current_music != "" else "music_menu")
	else:
		_music.stop()

func set_sfx_enabled(on: bool) -> void:
	sfx_on = on
	_save_settings()

func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	_apply_volume()
	_save_settings()

func _apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))

func _save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_8(1 if music_on else 0)
	f.store_8(1 if sfx_on else 0)
	f.store_float(volume)

func _load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
		if f != null:
			music_on = f.get_8() == 1
			sfx_on = f.get_8() == 1
			volume = clampf(f.get_float(), 0.0, 1.0)
