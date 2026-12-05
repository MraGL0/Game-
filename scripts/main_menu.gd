extends Control
## Главное меню (scenes/main_menu.tscn): рекорд и кнопки «Играть», «Правила»,
## «Настройки», «Выход». Кнопки подключены к функциям в самой сцене (раздел connection).


## Включает музыку меню и показывает рекорд из Records.
func _ready() -> void:
	SoundManager.play_menu_music()
	$RecordLabel.text = "Рекорд: %d" % Records.best


## Кнопка «Играть»: переход в игровую сцену.
func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/game.tscn")


## Кнопка «Настройки»: переход в настройки звука.
func _on_settings_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/settings.tscn")


## Кнопка «Правила»: переход на экран правил.
func _on_rules_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/rules.tscn")


## Кнопка «Выход»: закрывает игру.
func _on_quit_pressed() -> void:
	get_tree().quit()
