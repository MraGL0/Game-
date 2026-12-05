class_name Snake
extends RefCounted
## Змея: клетки тела, направление движения и отложенный рост.
## Только логика, без отрисовки — так её можно проверить тестами.

const START_LENGTH := 3

var cells: Array[Vector2i] = []  # cells[0] — голова, последняя — хвост
var direction := Vector2i.RIGHT  # куда змея поползёт на следующем шаге
var growth := 0  # на сколько клеток ещё вырасти

var _moved_direction := Vector2i.RIGHT  # куда змея ползла на последнем шаге


## Змея длиной length, голова в head, смотрит в dir, тело тянется назад.
func _init(head: Vector2i, dir: Vector2i = Vector2i.RIGHT, length: int = START_LENGTH) -> void:
	direction = dir
	_moved_direction = dir
	for i in length:
		cells.append(Grid.wrap(head - dir * i))


func head() -> Vector2i:
	return cells[0]


func length() -> int:
	return cells.size()


## Меняет направление. Разворот назад запрещён: змея поворачивает только
## вправо или влево относительно того, куда ползла на последнем шаге.
func turn(new_direction: Vector2i) -> void:
	if new_direction in Grid.DIRECTIONS and new_direction != -_moved_direction:
		direction = new_direction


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


func grow(amount: int) -> void:
	growth += amount


func occupies(cell: Vector2i) -> bool:
	return cells.has(cell)
