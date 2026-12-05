class_name BoardView
extends Node2D
## Рисует поле: землю, препятствия, змею, добычу и затемнение при слепоте.
## Правил игры здесь нет — только отрисовка того, что передала игровая сцена.

const TILE := 28
const SIZE := Vector2(Grid.WIDTH * TILE, Grid.HEIGHT * TILE)
const VISION_RADIUS := 2  # при слепоте видно клетки не дальше 2 от головы
const PREY_SCALE := 0.9  # добыча чуть меньше клетки

const GROUND := preload("res://assets/soil.png")
const OBSTACLE := preload("res://assets/lava.png")
const HEAD := preload("res://assets/snake_head.png")  # смотрит вправо
const BODY := preload("res://assets/snake_body.png")  # горизонтальный
const TAIL := preload("res://assets/snake_tail.png")  # кончик справа
const CORNER := preload("res://assets/snake_corner.png")  # соединяет верх и правую сторону
## Все части змеи нарисованы в одном масштабе: 40 пикселей картинки — одна клетка.
const SPRITE_SCALE := TILE / 40.0
## Центры входов трубы в картинке угла (в пикселях): верхний вход по x, правый по y.
## Входы смещены от середины картинки, поэтому угол рисуется со сдвигом.
const CORNER_OPENINGS := Vector2(11, 20)
const PREY_TEXTURES := {
	Prey.APPLE: preload("res://assets/apple.png"),
	Prey.BATTERY: preload("res://assets/battery.png"),
	Prey.CANISTER: preload("res://assets/fuel.png"),
	Prey.POISON: preload("res://assets/poison.png"),
	Prey.BURGER: preload("res://assets/burger.png"),
	Prey.EYE: preload("res://assets/eye.png"),
	Prey.MAP: preload("res://assets/map.png"),
}
const GRID_LINE := Color(0, 0, 0, 0.15)
const VEIL := Color(0.03, 0.03, 0.03)

var field: Field
var snake: Snake
var prey_kind: StringName
var prey_cell := Grid.NONE
var blind := false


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
		_draw_prey()  # поверх затемнения: добычу видно и при слепоте


func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell) * TILE, Vector2(TILE, TILE))


func _draw_grid_lines() -> void:
	for x in range(1, Grid.WIDTH):
		draw_line(Vector2(x * TILE, 0), Vector2(x * TILE, SIZE.y), GRID_LINE)
	for y in range(1, Grid.HEIGHT):
		draw_line(Vector2(0, y * TILE), Vector2(SIZE.x, y * TILE), GRID_LINE)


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


## Поворот спрайта угла, чтобы он соединил стороны a и b.
## Исходный спрайт соединяет верх и правую сторону; перебираем повороты по 90°.
func _corner_angle(a: Vector2i, b: Vector2i) -> float:
	var p := Vector2i.UP
	var q := Vector2i.RIGHT
	for k in 4:
		if (p == a and q == b) or (p == b and q == a):
			return k * PI / 2
		p = Vector2i(-p.y, p.x)  # поворот на 90° по часовой (ось y смотрит вниз)
		q = Vector2i(-q.y, q.x)
	return 0.0


## Рисует часть змеи в клетке, повернув её вокруг центра клетки.
## offset — левый верхний угол картинки относительно центра (по умолчанию картинка по центру).
func _draw_part(texture: Texture2D, cell: Vector2i, angle: float, offset: Variant = null) -> void:
	var size := texture.get_size() * SPRITE_SCALE
	var top_left: Vector2 = offset if offset != null else -size / 2
	draw_set_transform(Vector2(cell) * TILE + Vector2(TILE, TILE) / 2, angle)
	draw_texture_rect(texture, Rect2(top_left, size), false)
	draw_set_transform(Vector2.ZERO)


func _draw_veil() -> void:
	var head := snake.head()
	for y in Grid.HEIGHT:
		for x in Grid.WIDTH:
			var cell := Vector2i(x, y)
			if Grid.distance(cell, head) > VISION_RADIUS:
				draw_rect(_cell_rect(cell), VEIL)


func _draw_prey() -> void:
	var texture: Texture2D = PREY_TEXTURES[prey_kind]
	var fit := TILE * PREY_SCALE / maxf(texture.get_width(), texture.get_height())
	var size := texture.get_size() * fit
	var center := Vector2(prey_cell) * TILE + Vector2(TILE, TILE) / 2
	draw_texture_rect(texture, Rect2(center - size / 2, size), false)
