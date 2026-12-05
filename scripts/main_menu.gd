# scripts/main_menu.gd
extends Control

func _ready() -> void:
	SoundManager.play_menu_music()
	$RecordLabel.text = "Рекорд: %d" % Records.best

func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _on_settings_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/settings.tscn")

func _on_rules_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/rules.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()
