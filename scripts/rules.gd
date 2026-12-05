extends Control

func _ready() -> void:
	$BackButton.pressed.connect(_on_back_pressed)
	SoundManager.play_menu_music()

func _on_back_pressed() -> void:
	SoundManager.play_click()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
