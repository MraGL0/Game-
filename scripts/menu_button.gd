class_name SnakeMenuButton
extends TextureButton
## Кнопка с текстурой и подписью. Используется в меню и внутри игры.
##
## Подпись, размер и шрифт задаются в инспекторе (свойства ниже), сама кнопка
## собирает внешний вид в [method _ready]. При нажатии играет звук клика,
## а что делает нажатие — решает сцена, подключив сигнал pressed.

## Текст на кнопке.
@export var label_text := "Кнопка"
## Минимальный размер кнопки в пикселях.
@export var button_size := Vector2(280, 60)
## Размер шрифта подписи.
@export var font_size := 26


## Ставит текстуру (или цветную заглушку, если картинки нет), размер,
## подпись поверх текстуры и звук клика.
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
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE  # иначе заглушка забирает клики у кнопки
		add_child(bg)
	ignore_texture_size = true
	stretch_mode = TextureButton.STRETCH_SCALE
	custom_minimum_size = button_size

	# подпись поверх текстуры
	var label := Label.new()
	label.text = label_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var settings := LabelSettings.new()
	settings.font_size = font_size
	settings.font_color = Color.WHITE
	label.label_settings = settings
	add_child(label)

	# звук клика
	pressed.connect(SoundManager.play_click)
