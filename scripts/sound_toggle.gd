class_name SoundToggle
extends TextureButton

@export_enum("music", "sfx") var kind: String = "music"

const ON_COLOR := Color(0.35, 0.7, 0.3)
const OFF_COLOR := Color(0.45, 0.45, 0.45)

var _bg: ColorRect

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

func _toggle(is_on: bool) -> void:
	SoundManager.play_click()
	if kind == "music":
		SoundManager.set_music_enabled(is_on)
	else:
		SoundManager.set_sfx_enabled(is_on)
	refresh()

func refresh() -> void:
	var enabled := SoundManager.music_on if kind == "music" else SoundManager.sfx_on
	set_pressed_no_signal(enabled)
	if _bg:
		_bg.color = ON_COLOR if enabled else OFF_COLOR
	else:
		# с текстурой цвет фона не виден — затемняем кнопку, когда выключено
		modulate = Color.WHITE if enabled else Color(0.5, 0.5, 0.5)
