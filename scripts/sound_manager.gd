extends Node
## Автозагрузка SoundManager: музыка и звуковые эффекты для меню и игры.
##
## Подключена в project.godot (раздел autoload), поэтому доступна из любого
## скрипта как SoundManager и не пропадает при смене сцен — музыка играет без перерывов.
## Файлы, которых нет на диске, пропускаются: игра работает и без них, просто молча.
## Настройки (музыка вкл/выкл, звуки вкл/выкл, громкость) сохраняются в user://sound.save.

## Имя звукового эффекта → путь к файлу. Имя передаётся в [method play].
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
## Имя музыки → путь к файлу. Имя передаётся в [method play_music].
const MUSIC_PATHS := {
	"music_menu": "res://assets/background_music.mp3",
	"music_game": "res://sounds/music_game.ogg",
}
## Файл с настройками звука.
const SETTINGS_PATH := "user://sound.save"
## Сколько эффектов может звучать одновременно.
const POOL_SIZE := 6

## Включена ли музыка.
var music_on := true
## Включены ли звуковые эффекты.
var sfx_on := true
## Общая громкость от 0 до 1.
var volume := 1.0

## Загруженные эффекты: имя → AudioStream.
var _sfx: Dictionary = {}
## Загруженная музыка: имя → AudioStream (зациклена).
var _music_streams: Dictionary = {}
## Проигрыватели эффектов. Несколько, чтобы звуки не обрывали друг друга.
var _players: Array[AudioStreamPlayer] = []
## Проигрыватель музыки.
var _music: AudioStreamPlayer
## Имя музыки, которая играет сейчас. Пустая строка — музыка не выбрана.
var _current_music := ""


## Загружает настройки и все звуковые файлы, которые есть на диске,
## зацикливает музыку и создаёт проигрыватели.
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

## Играет эффект sound_name (ключ из SFX_PATHS) на свободном проигрывателе.
## Если все заняты, обрывает первый. Ничего не делает, если звуки выключены или файла нет.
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


## Звук клика кнопки. Короткая запись для play("click").
func play_click() -> void:
	play("click")

# --- музыка ---

## Включает музыку music_name (ключ из MUSIC_PATHS). Если она уже играет,
## не перезапускает её. Ничего не делает, если музыка выключена или файла нет.
func play_music(music_name: String) -> void:
	if not music_on or not _music_streams.has(music_name):
		return
	if _current_music == music_name and _music.playing:
		return
	_current_music = music_name
	_music.stream = _music_streams[music_name]
	_music.play()


## Музыка меню. Короткая запись для play_music("music_menu").
func play_menu_music() -> void:
	play_music("music_menu")


## Останавливает музыку и забывает, какая играла.
func stop_music() -> void:
	_current_music = ""
	_music.stop()

# --- настройки ---

## Включает или выключает музыку и сохраняет настройку.
## При включении продолжает последнюю музыку (или музыку меню).
func set_music_enabled(on: bool) -> void:
	music_on = on
	_save_settings()
	if on:
		play_music(_current_music if _current_music != "" else "music_menu")
	else:
		_music.stop()


## Включает или выключает звуковые эффекты и сохраняет настройку.
func set_sfx_enabled(on: bool) -> void:
	sfx_on = on
	_save_settings()


## Меняет общую громкость (0–1) и сохраняет настройку.
func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	_apply_volume()
	_save_settings()


## Применяет громкость к главной шине звука (Master, индекс 0).
## Громкость переводится в децибелы; ноль заменён на 0.0001, чтобы не получить минус бесконечность.
func _apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))


## Записывает настройки в файл: два байта (музыка, звуки) и громкость.
func _save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_8(1 if music_on else 0)
	f.store_8(1 if sfx_on else 0)
	f.store_float(volume)


## Читает настройки из файла, если он есть. Порядок чтения совпадает с порядком записи.
func _load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
		if f != null:
			music_on = f.get_8() == 1
			sfx_on = f.get_8() == 1
			volume = clampf(f.get_float(), 0.0, 1.0)
