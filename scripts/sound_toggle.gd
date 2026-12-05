class_name SoundToggle
extends TextureButton
## Переключатель «вкл/выкл» для музыки или звуков на экране настроек.
##
## Что переключать, задаётся свойством [member kind] в инспекторе.
## Состояние берётся из SoundManager и туда же сохраняется.
## Выключенный переключатель затемнён (или серый, если картинки кнопки нет).

## Что переключает кнопка: "music" — музыку, "sfx" — звуковые эффекты.
@export_enum("music", "sfx") var kind: String = "music"

## Цвет заглушки во включённом состоянии (если нет картинки кнопки).
const ON_COLOR := Color(0.35, 0.7, 0.3)
## Цвет заглушки в выключенном состоянии.
const OFF_COLOR := Color(0.45, 0.45, 0.45)

## Цветная заглушка вместо картинки. null, если картинка есть.
var _bg: ColorRect


## Делает кнопку переключателем, ставит картинку (или заглушку),
## показывает текущее состояние и подписывается на нажатия.
func _ready() -> void:
	toggle_mode = true
	ignore_texture_size = true
	stretch_mode = TextureButton.STRETCH_SCALE
	custom_minimum_size = Vector2(40, 40)

	var tex_path := "res://assets/button_small.png"
	if ResourceLoader.exists(tex_path):
		texture_normal = load(tex_path)
	else:
		_bg = ColorRect.new()
		_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_bg)

	refresh()
	toggled.connect(_toggle)


## Кнопку переключили: передаём новое состояние в SoundManager (он его сохранит).
func _toggle(is_on: bool) -> void:
	SoundManager.play_click()
	if kind == "music":
		SoundManager.set_music_enabled(is_on)
	else:
		SoundManager.set_sfx_enabled(is_on)
	refresh()


## Показывает текущее состояние из SoundManager: нажата ли кнопка и её цвет.
## set_pressed_no_signal не вызывает сигнал toggled, чтобы не зациклиться.
func refresh() -> void:
	var enabled := SoundManager.music_on if kind == "music" else SoundManager.sfx_on
	set_pressed_no_signal(enabled)
	if _bg:
		_bg.color = ON_COLOR if enabled else OFF_COLOR
	else:
		# с текстурой цвет фона не виден — затемняем кнопку, когда выключено
		modulate = Color.WHITE if enabled else Color(0.5, 0.5, 0.5)
