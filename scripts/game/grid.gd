class_name Grid
extends RefCounted
## Геометрия игрового поля: размер, переход через край и расстояния.
##
## Поле «замкнуто»: уползая за край, змея появляется с другой стороны.
## Поэтому и расстояния считаются с учётом перехода через край.
## Все функции статические: Grid не создают, а вызывают как Grid.wrap(...).
## Координаты клеток — Vector2i: x от 0 до WIDTH-1 слева направо, y от 0 до HEIGHT-1 сверху вниз.

## Ширина поля в клетках (по ТЗ).
const WIDTH := 20
## Длина (высота) поля в клетках (по ТЗ).
const HEIGHT := 25
## «Клетки нет» — например, добыча ещё не появилась. Таких координат на поле не бывает.
const NONE := Vector2i(-1, -1)
## Четыре направления движения: вверх, вправо, вниз, влево.
const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
## Половина ширины, округлённая вниз (10). Нужна для кратчайшего пути через край.
const HALF_WIDTH := floori(WIDTH / 2.0)
## Половина высоты, округлённая вниз (12).
const HALF_HEIGHT := floori(HEIGHT / 2.0)


## Возвращает клетку внутри поля, перенося координаты через край.
## Например, (-1, 0) превращается в (19, 0).
static func wrap(cell: Vector2i) -> Vector2i:
	return Vector2i(posmod(cell.x, WIDTH), posmod(cell.y, HEIGHT))


## Лежит ли клетка внутри поля без переноса через край.
## Нужна генератору: препятствия не переходят через край.
static func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < WIDTH and cell.y >= 0 and cell.y < HEIGHT


## Кратчайший сдвиг от from до to с учётом перехода через край.
## Например, от (19, 0) до (0, 0) — это (1, 0): один шаг вправо через край, а не 19 влево.
static func delta(from: Vector2i, to: Vector2i) -> Vector2i:
	var d := to - from
	if d.x > HALF_WIDTH:
		d.x -= WIDTH
	elif d.x < -HALF_WIDTH:
		d.x += WIDTH
	if d.y > HALF_HEIGHT:
		d.y -= HEIGHT
	elif d.y < -HALF_HEIGHT:
		d.y += HEIGHT
	return d


## Расстояние «по-королевски» (Чебышёва): сколько шагов, включая диагональные.
## Соседние клетки, в том числе по диагонали, находятся на расстоянии 1.
## Между клетками на расстоянии d лежит d-1 пустая клетка.
static func distance(a: Vector2i, b: Vector2i) -> int:
	var d := delta(a, b)
	return maxi(absi(d.x), absi(d.y))


## Центральная клетка поля (10, 12): там змея появляется в начале уровня.
static func center() -> Vector2i:
	return Vector2i(HALF_WIDTH, HALF_HEIGHT)
