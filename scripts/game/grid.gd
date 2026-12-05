class_name Grid
extends RefCounted
## Геометрия игрового поля: размер, переход через край и расстояния.
##
## Поле «замкнуто»: уползая за край, змея появляется с другой стороны.
## Поэтому и расстояния считаются с учётом перехода через край.

const WIDTH := 20
const HEIGHT := 25
const NONE := Vector2i(-1, -1)  # «клетки нет», например добыча ещё не появилась
const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const HALF_WIDTH := floori(WIDTH / 2.0)
const HALF_HEIGHT := floori(HEIGHT / 2.0)


## Возвращает клетку внутри поля, перенося координаты через край.
static func wrap(cell: Vector2i) -> Vector2i:
	return Vector2i(posmod(cell.x, WIDTH), posmod(cell.y, HEIGHT))


static func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < WIDTH and cell.y >= 0 and cell.y < HEIGHT


## Кратчайший сдвиг от from до to с учётом перехода через край.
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
static func distance(a: Vector2i, b: Vector2i) -> int:
	var d := delta(a, b)
	return maxi(absi(d.x), absi(d.y))


static func center() -> Vector2i:
	return Vector2i(HALF_WIDTH, HALF_HEIGHT)
