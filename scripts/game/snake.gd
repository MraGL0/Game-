class_name Snake
extends RefCounted
## Змея: клетки тела, направление движения и отложенный рост.
##
## Только логика, без отрисовки — так её можно проверить тестами.
## Рост «отложенный»: [method grow] только запоминает, на сколько вырасти,
## а при каждом [method move] хвост остаётся на месте, пока запас не кончится.

## Длина змеи в начале каждого уровня (по ТЗ).
const START_LENGTH := 3

## Клетки тела: cells[0] — голова, последняя — хвост.
var cells: Array[Vector2i] = []
## Куда змея поползёт на следующем шаге.
var direction := Vector2i.RIGHT
## На сколько клеток змее ещё предстоит вырасти.
var growth := 0

## Куда змея ползла на последнем шаге. По нему запрещается разворот назад.
var _moved_direction := Vector2i.RIGHT


## Змея длиной length, голова в head, смотрит в dir, тело тянется назад.
func _init(head: Vector2i, dir: Vector2i = Vector2i.RIGHT, length: int = START_LENGTH) -> void:
	direction = dir
	_moved_direction = dir
	for i in length:
		cells.append(Grid.wrap(head - dir * i))


## Клетка головы.
func head() -> Vector2i:
	return cells[0]


## Текущая длина в клетках (без ещё не выросших).
func length() -> int:
	return cells.size()


## Меняет направление. Разворот назад запрещён: змея поворачивает только
## вправо или влево относительно того, куда ползла на последнем шаге.
## Сравнение с последним шагом, а не с direction, не даёт развернуться двумя
## быстрыми нажатиями за один шаг (например, вверх и сразу влево, когда ползёт вправо).
func turn(new_direction: Vector2i) -> void:
	if new_direction in Grid.DIRECTIONS and new_direction != -_moved_direction:
		direction = new_direction


## Куда попадёт голова на следующем шаге (с переходом через край).
func next_head() -> Vector2i:
	return Grid.wrap(head() + direction)


## Врежется ли голова в тело, если переползёт в cell.
## Хвост на этом шаге уползёт, поэтому в него врезаться нельзя — если змея не растёт.
func hits_itself(cell: Vector2i) -> bool:
	var body_end := cells.size() if growth > 0 else cells.size() - 1
	return cells.slice(0, body_end).has(cell)


## Шаг вперёд: новая голова, а хвост остаётся на месте, пока змея растёт.
func move() -> void:
	cells.push_front(next_head())
	_moved_direction = direction
	if growth > 0:
		growth -= 1
	else:
		cells.pop_back()


## Запоминает, что змея должна вырасти на amount клеток в следующих шагах.
func grow(amount: int) -> void:
	growth += amount


## Занимает ли змея клетку cell.
func occupies(cell: Vector2i) -> bool:
	return cells.has(cell)
