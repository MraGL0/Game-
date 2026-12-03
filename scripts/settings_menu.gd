extends Control

@onready var _slider: HSlider = $CenterContainer/VBoxContainer/VolumeRow/VolumeSlider
@onready var _back: SnakeMenuButton = $CenterContainer/VBoxContainer/BackButton

func _ready() -> void:
	print("настройки: громкость из SoundPlayer = ", SoundPlayer.volume)
	_slider.set_value_no_signal(SoundPlayer.volume)
	_slider.value_changed.connect(_on_volume_changed)


func _on_volume_changed(value: float) -> void:
	print("ползунок передал: ", value)
	SoundPlayer.set_volume(value)

func _on_back() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
