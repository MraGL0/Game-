extends Control
## Экран настроек (scenes/settings.tscn): переключатели музыки и звуков
## (у них свой скрипт SoundToggle) и ползунок громкости.
## Кнопка «Назад» подключена к [method _on_back] в самой сцене.

## Ползунок общей громкости, от 0 до 1.
@onready var _slider: HSlider = $CenterContainer/VBoxContainer/VolumeRow/VolumeSlider


## Ставит ползунок в сохранённое положение и подписывается на его изменения.
## set_value_no_signal не вызывает сигнал, чтобы настройка не перезаписывалась при открытии экрана.
func _ready() -> void:
	_slider.set_value_no_signal(SoundManager.volume)
	_slider.value_changed.connect(_on_volume_changed)


## Ползунок сдвинули: громкость меняется и сохраняется сразу.
func _on_volume_changed(value: float) -> void:
	SoundManager.set_volume(value)


## Кнопка «Назад»: возврат в главное меню.
func _on_back() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
