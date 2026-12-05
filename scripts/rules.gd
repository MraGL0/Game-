extends Control
## Экран правил. Кнопка «Назад» подключена к _on_back_pressed в сцене rules.tscn,
## а звук клика она играет сама (SnakeMenuButton).

func _ready() -> void:
	SoundManager.play_menu_music()


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
