class_name SnakeMenuButton
extends TextureButton

@export var label_text := "Кнопка"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# внешний вид
	var tex_path := "res://assets/button_normal.png"
	if ResourceLoader.exists(tex_path):
		texture_normal = load(tex_path)
	else:
		# временный вид: цветной прямоугольник вместо текстуры
		var bg := ColorRect.new()
		bg.color = Color(0.3, 0.45, 0.25)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(bg)
	ignore_texture_size = true
	stretch_mode = TextureButton.STRETCH_SCALE
	custom_minimum_size = Vector2(280, 60)

	# подпись поверх текстуры
	var label := Label.new()
	label.text = label_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var settings := LabelSettings.new()
	settings.font_size = 26
	settings.font_color = Color.WHITE
	label.label_settings = settings
	add_child(label)

	# звук клика
	pressed.connect(func(): SoundPlayer.play_click())


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
