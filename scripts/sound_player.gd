extends Node

const MUSIC_PATH := "res://assets/background_music.mp3"
const CLICK_PATH := "res://assets/click.wav"
const SAVE_PATH := "user://sound.save"
const VOLUME_PATH := "user://volume.save"

const MUSIC_HEADROOM_DB := 0.0  # запас, чтобы трек не перегружал выход

var music_on := true
var sfx_on := true
var volume := 1.0

var _music: AudioStreamPlayer
var _click: AudioStreamPlayer

func _ready() -> void:
	_load_state()
	_music = AudioStreamPlayer.new()
	_click = AudioStreamPlayer.new()
	_music.volume_db = MUSIC_HEADROOM_DB
	if ResourceLoader.exists(MUSIC_PATH):
		_music.stream = load(MUSIC_PATH)
	if ResourceLoader.exists(CLICK_PATH):
		_click.stream = load(CLICK_PATH)
	_music.finished.connect(_on_music_finished)
	add_child(_music)
	add_child(_click)
	_apply_volume()  # громкость применяется сразу при старте игры
	

func play_click() -> void:
	if sfx_on and _click.stream:
		_click.play()

func play_music() -> void:
	if music_on and _music.stream and not _music.playing:
		_music.play()

func set_music_enabled(on: bool) -> void:
	music_on = on
	_save_state()
	if on:
		play_music()
	else:
		_music.stop()

func set_sfx_enabled(on: bool) -> void:
	sfx_on = on
	_save_state()

func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	_apply_volume()
	_save_volume()

func _apply_volume() -> void:
	# 0 дБ — максимум шины; clamp защищает от -inf при нуле
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))

func _on_music_finished() -> void:
	if music_on:
		_music.play()

func _save_state() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_8(1 if music_on else 0)
	f.store_8(1 if sfx_on else 0)

func _load_state() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f == null:
			return
		music_on = f.get_8() == 1
		sfx_on = f.get_8() == 1
	_load_volume()

func _save_volume() -> void:
	var f := FileAccess.open(VOLUME_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_float(volume)

func _load_volume() -> void:
	if FileAccess.file_exists(VOLUME_PATH):
		var f := FileAccess.open(VOLUME_PATH, FileAccess.READ)
		if f == null:
			return
		volume = clampf(f.get_float(), 0.0, 1.0)
