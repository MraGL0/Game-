class_name Prey
extends RefCounted
## Правила добычи: какая появится следующей, где и сколько её нужно на уровень.

const APPLE := &"apple"
const BATTERY := &"battery"
const CANISTER := &"canister"
const POISON := &"poison"
const BURGER := &"burger"
const EYE := &"eye"
const MAP := &"map"

## Шансы появления в процентах (в сумме 100).
const CHANCES := {
	APPLE: 70,
	BATTERY: 10,
	CANISTER: 5,
	POISON: 6,
	BURGER: 3,
	EYE: 6,
}
const CANISTER_LIMIT := 3  # канистр за уровень

const BURGER_GROWTH := 5
const BURGER_GROWTH_LONG := 2  # если змея длиннее BURGER_LONG_SNAKE
const BURGER_LONG_SNAKE := 40

## Сколько добычи нужно собрать на уровне (вместе с картой).
const REQUIRED_MIN := 10
const REQUIRED_MIN_STEP := 5
const REQUIRED_START_MAX := 15
const REQUIRED_MAX_STEP := 10
const REQUIRED_LIMIT := 50

const MAX_OBSTACLE_NEIGHBORS := 2  # вокруг добычи не может быть 3 препятствия и больше


static func required_for_level(rng: RandomNumberGenerator, level: int) -> int:
	var low := mini(REQUIRED_MIN + REQUIRED_MIN_STEP * (level - 1), REQUIRED_LIMIT)
	var high := clampi(REQUIRED_START_MAX + REQUIRED_MAX_STEP * (level - 1), low, REQUIRED_LIMIT)
	return rng.randi_range(low, high)


## Какая добыча появится, если уже собрано collected из required.
## Последняя — всегда карта, предпоследняя и следующая после яда или глаза — яблоко.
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
	var roll := rng.randi_range(1, total)
	for kind in CHANCES:
		if not _allowed(kind, canisters_used):
			continue
		roll -= CHANCES[kind]
		if roll <= 0:
			return kind
	return APPLE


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


static func _allowed(kind: StringName, canisters_used: int) -> bool:
	return kind != CANISTER or canisters_used < CANISTER_LIMIT


## Соседи по четырём сторонам: три препятствия вокруг — это тупик.
static func _obstacle_neighbors(cell: Vector2i, field: Field) -> int:
	var n := 0
	for d in Grid.DIRECTIONS:
		if field.has_obstacle(Grid.wrap(cell + d)):
			n += 1
	return n


## Клетки, куда можно доползти от start в обход препятствий (поиск в ширину).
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
