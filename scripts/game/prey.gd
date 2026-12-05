class_name Prey
extends RefCounted
## Правила добычи: какая появится следующей, где и сколько её нужно на уровень.
##
## Все функции статические и получают генератор случайных чисел параметром,
## поэтому тесты могут задать seed и получать одинаковый результат.
## Эффекты добычи (ускорение, яд и т. д.) применяет game.gd, здесь только правила появления.

## Яблоко: без эффекта, снимает яд и слепоту.
const APPLE := &"apple"
## Батарейка: ускорение на 50%, пока не собрано 3 добычи.
const BATTERY := &"battery"
## Канистра: на поле появляется новая лужа.
const CANISTER := &"canister"
## Яд: управление перевёрнуто до яблока.
const POISON := &"poison"
## Бургер: змея растёт на 5 клеток (или на 2, если она длиннее 40).
const BURGER := &"burger"
## Глаз: слепота до яблока.
const EYE := &"eye"
## Карта: последняя добыча уровня, ведёт на следующий.
const MAP := &"map"

## Шансы появления в процентах (в сумме 100). Карты здесь нет: она появляется только последней.
const CHANCES := {
	APPLE: 70,
	BATTERY: 10,
	CANISTER: 5,
	POISON: 6,
	BURGER: 3,
	EYE: 6,
}
## Сколько канистр может появиться за уровень.
const CANISTER_LIMIT := 3

## На сколько вырастает змея от бургера.
const BURGER_GROWTH := 5
## На сколько вырастает от бургера змея длиннее BURGER_LONG_SNAKE.
const BURGER_GROWTH_LONG := 2
## Длина, после которой бургер даёт меньше роста.
const BURGER_LONG_SNAKE := 40

## Нижняя граница нужной добычи на первом уровне. Нужная добыча считается вместе с картой.
const REQUIRED_MIN := 10
## На сколько растёт нижняя граница с каждым уровнем.
const REQUIRED_MIN_STEP := 5
## Верхняя граница нужной добычи на первом уровне.
const REQUIRED_START_MAX := 15
## На сколько растёт верхняя граница с каждым уровнем.
const REQUIRED_MAX_STEP := 10
## Больше этого добычи на уровень не бывает.
const REQUIRED_LIMIT := 50

## Сколько препятствий может быть вокруг добычи (по 4 сторонам). Три и больше — тупик.
const MAX_OBSTACLE_NEIGHBORS := 2


## Сколько добычи нужно собрать на уровне level: случайно между нижней
## и верхней границей уровня. Уровень 1 — от 10 до 15, уровень 2 — от 15 до 25 и т. д.
static func required_for_level(rng: RandomNumberGenerator, level: int) -> int:
	var low := mini(REQUIRED_MIN + REQUIRED_MIN_STEP * (level - 1), REQUIRED_LIMIT)
	var high := clampi(REQUIRED_START_MAX + REQUIRED_MAX_STEP * (level - 1), low, REQUIRED_LIMIT)
	return rng.randi_range(low, high)


## Какая добыча появится, если уже собрано collected из required.
## Последняя — всегда карта, предпоследняя и следующая после яда или глаза — яблоко.
## Иначе вид выбирается по CHANCES; канистра исключается, если лимит за уровень исчерпан.
static func next_kind(rng: RandomNumberGenerator, collected: int, required: int,
		apple_forced: bool, canisters_used: int) -> StringName:
	if collected >= required - 1:
		return MAP
	if collected == required - 2 or apple_forced:
		return APPLE
	var total := 0
	for kind in CHANCES:
		if _allowed(kind, canisters_used):
			total += CHANCES[kind]
	# «Рулетка»: случайное число от 1 до суммы шансов попадает в отрезок одного из видов.
	var roll := rng.randi_range(1, total)
	for kind in CHANCES:
		if not _allowed(kind, canisters_used):
			continue
		roll -= CHANCES[kind]
		if roll <= 0:
			return kind
	return APPLE


## На сколько вырастает змея от бургера при длине snake_length.
static func burger_growth(snake_length: int) -> int:
	return BURGER_GROWTH_LONG if snake_length > BURGER_LONG_SNAKE else BURGER_GROWTH


## Случайная свободная клетка, до которой змея может доползти и вокруг которой
## меньше трёх препятствий. Grid.NONE — если такой клетки нет.
static func pick_cell(rng: RandomNumberGenerator, field: Field, snake: Snake) -> Vector2i:
	var reachable := _reachable_from(snake.head(), field)
	var candidates: Array[Vector2i] = []
	for cell: Vector2i in reachable:
		if snake.occupies(cell) or _obstacle_neighbors(cell, field) > MAX_OBSTACLE_NEIGHBORS:
			continue
		candidates.append(cell)
	if candidates.is_empty():
		return Grid.NONE
	return candidates[rng.randi_range(0, candidates.size() - 1)]


## Может ли появиться добыча kind: канистра — только пока не исчерпан лимит за уровень.
static func _allowed(kind: StringName, canisters_used: int) -> bool:
	return kind != CANISTER or canisters_used < CANISTER_LIMIT


## Сколько препятствий вокруг клетки по четырём сторонам: три препятствия вокруг — это тупик.
static func _obstacle_neighbors(cell: Vector2i, field: Field) -> int:
	var n := 0
	for d in Grid.DIRECTIONS:
		if field.has_obstacle(Grid.wrap(cell + d)):
			n += 1
	return n


## Клетки, куда можно доползти от start в обход препятствий (поиск в ширину).
## Возвращает словарь: ключи — достижимые клетки.
## Тело змеи не учитывается: пока она ползёт к добыче, тело освобождает дорогу.
static func _reachable_from(start: Vector2i, field: Field) -> Dictionary:
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		for d in Grid.DIRECTIONS:
			var next := Grid.wrap(cell + d)
			if not seen.has(next) and not field.has_obstacle(next):
				seen[next] = true
				queue.append(next)
	return seen
