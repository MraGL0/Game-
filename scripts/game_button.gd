class_name InGameButton
extends TextureButton

@export var label_text := "Пауза"
@export var action := "pause" # "pause" или "menu"

func _ready() -> void:
	# вид — как у кнопок меню
	texture_normal = load("res://assets/button_normal.png")
	ignore_texture_size = true
	stretch_mode = TextureButton.STRETCH_SCALE
	custom_minimum_size = Vector2(200, 50)

	var label := Label.new()
	label.text = label_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var settings := LabelSettings.new()
	settings.font_size = 22
	settings.font_color = Color.WHITE
	label.label_settings = settings
	add_child(label)

	# кнопка должна работать и во время игры, и на паузе
	# (WHEN_PAUSED работает только на паузе — поставить паузу было бы нельзя)
	process_mode = Node.PROCESS_MODE_ALWAYS

	pressed.connect(_on_pressed)

func _on_pressed() -> void:
	SoundManager.play_click()
	match action:
		"pause":
			var tree := get_tree()
			tree.paused = not tree.paused
			modulate = Color(0.6, 0.6, 0.6) if tree.paused else Color.WHITE
		"menu":
			get_tree().paused = false # обязательно снять паузу перед выходом
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
