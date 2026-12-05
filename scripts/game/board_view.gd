class_name BoardView
extends Node2D
## Рисует поле: землю, препятствия, змею, добычу и затемнение при слепоте.
##
## Правил игры здесь нет — только отрисовка того, что передала игровая сцена
## через свойства [member field], [member snake], [member prey_kind], [member prey_cell],
## [member blind]. Всё рисуется в [method _draw]; перерисовку запрашивает game.gd
## через queue_redraw() после каждого шага.

## Размер клетки на экране, в пикселях.
const TILE := 28
## Размер всего поля в пикселях (20 × 25 клеток).
const SIZE := Vector2(Grid.WIDTH * TILE, Grid.HEIGHT * TILE)
## При слепоте видно клетки не дальше этого расстояния от головы.
const VISION_RADIUS := 2
## Добыча рисуется чуть меньше клетки: 0.9 от её размера.
const PREY_SCALE := 0.9

## Текстура земли, повторяется по всему полю.
const GROUND := preload("res://assets/soil.png")
## Текстура клетки препятствия (одна для луж, рек и озёр).
const OBSTACLE := preload("res://assets/lava.png")
## Голова змеи. В картинке смотрит вправо.
const HEAD := preload("res://assets/snake_head.png")
## Прямой кусок тела. В картинке лежит горизонтально.
const BODY := preload("res://assets/snake_body.png")
## Хвост. В картинке кончик справа.
const TAIL := preload("res://assets/snake_tail.png")
## Поворот тела. В картинке соединяет верхнюю и правую стороны.
const CORNER := preload("res://assets/snake_corner.png")
## Все части змеи нарисованы в одном масштабе: 40 пикселей картинки — одна клетка.
const SPRITE_SCALE := TILE / 40.0
## Центры входов трубы в картинке угла (в пикселях): верхний вход по x, правый по y.
## Входы смещены от середины картинки, поэтому угол рисуется со сдвигом.
const CORNER_OPENINGS := Vector2(11, 20)
## Картинка для каждого вида добычи.
const PREY_TEXTURES := {
	Prey.APPLE: preload("res://assets/apple.png"),
	Prey.BATTERY: preload("res://assets/battery.png"),
	Prey.CANISTER: preload("res://assets/fuel.png"),
	Prey.POISON: preload("res://assets/poison.png"),
	Prey.BURGER: preload("res://assets/burger.png"),
	Prey.EYE: preload("res://assets/eye.png"),
	Prey.MAP: preload("res://assets/map.png"),
}
## Цвет тонкой сетки между клетками.
const GRID_LINE := Color(0, 0, 0, 0.15)
## Цвет затемнения клеток при слепоте.
const VEIL := Color(0.03, 0.03, 0.03)

## Препятствия, которые нужно нарисовать.
var field: Field
## Змея, которую нужно нарисовать.
var snake: Snake
## Вид добычи на поле.
var prey_kind: StringName
## Клетка добычи или Grid.NONE, если добычи нет.
var prey_cell := Grid.NONE
## Включена слепота от глаза.
var blind := false


## Рисует всё поле слоями снизу вверх: земля, сетка, препятствия, змея,
## затемнение слепоты, добыча (поверх затемнения — её видно и при слепоте).
func _draw() -> void:
	draw_texture_rect(GROUND, Rect2(Vector2.ZERO, SIZE), true)
	_draw_grid_lines()
	if field:
		for cell: Vector2i in field.cells:
			draw_texture_rect(OBSTACLE, _cell_rect(cell), false)
	if snake:
		_draw_snake()
		if blind:
			_draw_veil()
	if prey_cell != Grid.NONE:
		_draw_prey()


## Прямоугольник клетки в пикселях относительно левого верхнего угла поля.
func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell) * TILE, Vector2(TILE, TILE))


## Тонкие линии между клетками, чтобы игроку было видно сетку.
func _draw_grid_lines() -> void:
	for x in range(1, Grid.WIDTH):
		draw_line(Vector2(x * TILE, 0), Vector2(x * TILE, SIZE.y), GRID_LINE)
	for y in range(1, Grid.HEIGHT):
		draw_line(Vector2(0, y * TILE), Vector2(SIZE.x, y * TILE), GRID_LINE)


## Рисует змею по сегментам. Для каждого сегмента смотрит, где соседние,
## и выбирает картинку: голова, хвост, прямой кусок или угол, и её поворот.
func _draw_snake() -> void:
	var cells := snake.cells
	var n := cells.size()
	for i in n:
		var cell := cells[i]
		# направления к соседним сегментам с учётом перехода через край
		var to_head := Grid.delta(cell, cells[i - 1]) if i > 0 else Vector2i.ZERO
		var to_tail := Grid.delta(cell, cells[i + 1]) if i < n - 1 else Vector2i.ZERO
		if i == 0:
			var facing := -to_tail if n > 1 else snake.direction
			_draw_part(HEAD, cell, Vector2(facing).angle())
		elif i == n - 1:
			_draw_part(TAIL, cell, Vector2(-to_head).angle())
		elif to_head == -to_tail:
			_draw_part(BODY, cell, Vector2(to_head).angle())
		else:
			_draw_part(CORNER, cell, _corner_angle(to_head, to_tail), -CORNER_OPENINGS * SPRITE_SCALE)


## Поворот картинки угла (в радианах), чтобы она соединила стороны a и b.
## Исходная картинка соединяет верх и правую сторону; перебираем повороты по 90°.
func _corner_angle(a: Vector2i, b: Vector2i) -> float:
	var p := Vector2i.UP
	var q := Vector2i.RIGHT
	for k in 4:
		if (p == a and q == b) or (p == b and q == a):
			return k * PI / 2
		p = Vector2i(-p.y, p.x)  # поворот на 90° по часовой (ось y смотрит вниз)
		q = Vector2i(-q.y, q.x)
	return 0.0


## Рисует часть змеи в клетке, повернув её на angle вокруг центра клетки.
## offset — левый верхний угол картинки относительно центра клетки
## (по умолчанию картинка ставится ровно по центру).
func _draw_part(texture: Texture2D, cell: Vector2i, angle: float, offset: Variant = null) -> void:
	var size := texture.get_size() * SPRITE_SCALE
	var top_left: Vector2 = offset if offset != null else -size / 2
	draw_set_transform(Vector2(cell) * TILE + Vector2(TILE, TILE) / 2, angle)
	draw_texture_rect(texture, Rect2(top_left, size), false)
	draw_set_transform(Vector2.ZERO)


## Закрашивает все клетки дальше [constant VISION_RADIUS] от головы (с учётом перехода через край).
func _draw_veil() -> void:
	var head := snake.head()
	for y in Grid.HEIGHT:
		for x in Grid.WIDTH:
			var cell := Vector2i(x, y)
			if Grid.distance(cell, head) > VISION_RADIUS:
				draw_rect(_cell_rect(cell), VEIL)


## Рисует добычу по центру её клетки, вписав картинку в клетку с сохранением пропорций.
func _draw_prey() -> void:
	var texture: Texture2D = PREY_TEXTURES[prey_kind]
	var fit := TILE * PREY_SCALE / maxf(texture.get_width(), texture.get_height())
	var size := texture.get_size() * fit
	var center := Vector2(prey_cell) * TILE + Vector2(TILE, TILE) / 2
	draw_texture_rect(texture, Rect2(center - size / 2, size), false)
