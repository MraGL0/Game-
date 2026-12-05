extends Control
## Экран правил (scenes/rules.tscn). Текст правил записан в сцене, в узле RichTextLabel.
## Кнопка «Назад» подключена к [method _on_back_pressed] в самой сцене,
## а звук клика она играет сама (SnakeMenuButton).


## Включает музыку меню (если она ещё не играет).
func _ready() -> void:
	SoundManager.play_menu_music()


## Кнопка «Назад»: возврат в главное меню.
func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
