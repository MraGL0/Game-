# scripts/main_menu.gd
extends Control

const RECORD_PATH := "user://record.save"

func _ready() -> void:
	SoundPlayer.play_music()
	print("меню: вызываю play_music")
	$RecordLabel.text = "Рекорд: %d" % _load_record()

func _load_record() -> int:
	if FileAccess.file_exists(RECORD_PATH):
		var f := FileAccess.open(RECORD_PATH, FileAccess.READ)
		if f:
			return f.get_32()
	return 0

func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _on_settings_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/settings.tscn")

func _on_rules_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/rules.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()
