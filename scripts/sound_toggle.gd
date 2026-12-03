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

	var tex_path := "res://assets/button_smalll.png"
	if ResourceLoader.exists(tex_path):
		texture_normal = load(tex_path)
	else:
		_bg = ColorRect.new()
		_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_bg)

	refresh()
	toggled.connect(_toggle)

func _toggle(pressed: bool) -> void:
	SoundPlayer.play_click()
	if kind == "music":
		SoundPlayer.set_music_enabled(pressed)
	else:
		SoundPlayer.set_sfx_enabled(pressed)
	refresh()

func refresh() -> void:
	var enabled := SoundPlayer.music_on if kind == "music" else SoundPlayer.sfx_on
	button_pressed = enabled
	if _bg:
		_bg.color = ON_COLOR if enabled else OFF_COLOR
