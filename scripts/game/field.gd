class_name Field
extends RefCounted
## Препятствия на поле и их генерация по правилам ТЗ.
##
## Виды препятствий:
## - лужа — одна клетка;
## - река — прямая линия из 2–7 клеток, горизонтальная или вертикальная;
## - озеро — прямоугольник от 2×2 до 4×4. Стоит отдельно или, с шансом 50%,
##   на конце реки. К озеру примыкают максимум две реки, и не с противоположных сторон.
##
## «Расстояние N клеток» понимается как N пустых клеток между препятствиями.
## Для препятствий разных видов действует большее из двух требований.
## Река и озеро, соединённые друг с другом, могут касаться.

## Вид препятствия «лужа».
const PUDDLE := &"puddle"
## Вид препятствия «река».
const RIVER := &"river"
## Вид препятствия «озеро».
const LAKE := &"lake"

## Сколько пустых клеток должно быть вокруг препятствия каждого вида.
const GAP := {PUDDLE: 1, RIVER: 2, LAKE: 3}
## Наибольший зазор из GAP: дальше этого расстояния соседей при проверке можно не смотреть.
const MAX_GAP := 3
## В этом радиусе от любой клетки змеи препятствий нет.
const SNAKE_SAFE_RADIUS := 2
## Наибольшее число клеток, занятых препятствиями.
const MAX_CELLS := 160

## Правила количества луж. Количество выбирается случайно от min до «текущего максимума»:
## start на первом уровне, +step за каждый следующий, но не больше max.
const PUDDLE_COUNT := {"min": 5, "max": 30, "start": 5, "step": 5}
## Правила количества рек (как у PUDDLE_COUNT).
const RIVER_COUNT := {"min": 1, "max": 7, "start": 1, "step": 1}
## Правила количества озёр (как у PUDDLE_COUNT).
const LAKE_COUNT := {"min": 1, "max": 6, "start": 1, "step": 1}

## Самая короткая река, в клетках.
const RIVER_LENGTH_MIN := 2
## Самая длинная река, в клетках.
const RIVER_LENGTH_MAX := 7
## Наименьшая сторона озера, в клетках.
const LAKE_SIZE_MIN := 2
## Наибольшая сторона озера, в клетках.
const LAKE_SIZE_MAX := 4
## Шанс, что у реки на конце будет озеро.
const LAKE_AT_RIVER_END_CHANCE := 0.5
## Сколько рек может примыкать к одному озеру.
const MAX_RIVERS_PER_LAKE := 2

## Сколько случайных мест пробовать для одного объекта, прежде чем сдаться.
const PLACE_ATTEMPTS := 300
## Сколько раз пересобирать поле целиком, если не удалось поставить минимум объектов.
const FIELD_ATTEMPTS := 20

## Все клетки препятствий: Vector2i → вид (PUDDLE, RIVER или LAKE).
## По этому словарю игра проверяет столкновения, а BoardView рисует поле.
var cells := {}
## Объекты целиком, в порядке появления. Каждый — словарь:
## kind — вид; cells — его клетки; links — индексы соединённых объектов (река ↔ озеро);
## river_sides — у озера стороны, к которым примыкают реки; origin и size — у озера
## левый верхний угол и размер.
var objects: Array[Dictionary] = []

## Генератор случайных чисел (общий с игрой, чтобы тесты могли задать seed).
var _rng: RandomNumberGenerator
## Клетка → индекс объекта в objects. Нужен, чтобы знать, каким объектам можно касаться.
var _owner := {}
## Клетки змеи, вокруг которых нельзя ставить препятствия.
var _snake_cells: Array[Vector2i] = []


## rng — генератор случайных чисел. Без него создаётся свой со случайным seed.
func _init(rng: RandomNumberGenerator = null) -> void:
	if rng:
		_rng = rng
	else:
		_rng = RandomNumberGenerator.new()
		_rng.randomize()


## Текущий максимум для уровня: стартовое значение + шаг за каждый уровень, но не больше max.
static func max_count(rule: Dictionary, level: int) -> int:
	return clampi(rule["start"] + rule["step"] * (level - 1), rule["min"], rule["max"])


## Есть ли препятствие в клетке.
func has_obstacle(cell: Vector2i) -> bool:
	return cells.has(cell)


## Сколько объектов вида kind на поле.
func count(kind: StringName) -> int:
	var n := 0
	for o in objects:
		if o["kind"] == kind:
			n += 1
	return n


## Создаёт новое поле для уровня. Препятствия не появятся рядом с клетками змеи.
## Количество каждого вида выбирается случайно в пределах уровня. Если минимум
## не удалось поставить, поле пересобирается заново (до FIELD_ATTEMPTS раз).
func generate(level: int, snake_cells: Array[Vector2i]) -> void:
	_snake_cells = snake_cells
	for attempt in FIELD_ATTEMPTS:
		_clear()
		var rivers := _rng.randi_range(RIVER_COUNT["min"], max_count(RIVER_COUNT, level))
		var lakes := _rng.randi_range(LAKE_COUNT["min"], max_count(LAKE_COUNT, level))
		var puddles := _rng.randi_range(PUDDLE_COUNT["min"], max_count(PUDDLE_COUNT, level))
		_fill(rivers, lakes, puddles)
		if _minimums_met():
			return


## Лужа от канистры: одна клетка по тем же правилам. false — если места нет.
func add_puddle(snake_cells: Array[Vector2i]) -> bool:
	_snake_cells = snake_cells
	if cells.size() >= MAX_CELLS:
		return false
	return _place_puddle()


# ---------- сборка поля ----------

## Убирает все препятствия.
func _clear() -> void:
	cells.clear()
	objects.clear()
	_owner.clear()


## Поставлено ли хотя бы минимальное количество луж, рек и озёр.
func _minimums_met() -> bool:
	return (count(RIVER) >= RIVER_COUNT["min"]
		and count(LAKE) >= LAKE_COUNT["min"]
		and count(PUDDLE) >= PUDDLE_COUNT["min"])


## Расставляет объекты: сначала реки (часть — вместе с озёрами на концах),
## потом оставшиеся озёра отдельно, в конце лужи. Крупные объекты идут первыми,
## пока на поле есть место.
func _fill(rivers: int, lakes: int, puddles: int) -> void:
	var lakes_left := lakes
	for i in rivers:
		var budget := _budget(rivers - i - 1, lakes_left, puddles)
		if _place_river(lakes_left > 0, budget) == LAKE:
			lakes_left -= 1
	for i in lakes_left:
		_place_lake(_budget(0, lakes_left - i - 1, puddles))
	for i in puddles:
		if cells.size() >= MAX_CELLS:
			break
		_place_puddle()


## Сколько клеток можно занять сейчас, оставив минимум места для объектов, что ещё впереди.
func _budget(rivers_left: int, lakes_left: int, puddles_left: int) -> int:
	var reserve := rivers_left * RIVER_LENGTH_MIN + lakes_left * LAKE_SIZE_MIN * LAKE_SIZE_MIN + puddles_left
	return MAX_CELLS - cells.size() - reserve


## Ставит реку. Возвращает LAKE, если вместе с ней появилось новое озеро,
## RIVER — если река поставлена, &"" — если места не нашлось.
func _place_river(new_lake_allowed: bool, budget: int) -> StringName:
	if _rng.randf() < LAKE_AT_RIVER_END_CHANCE:
		var options: Array[StringName] = []
		if new_lake_allowed:
			options.append(&"new_lake")
		if not _lakes_open_for_river().is_empty():
			options.append(&"existing_lake")
		while not options.is_empty():
			var option: StringName = options.pop_at(_rng.randi_range(0, options.size() - 1))
			if option == &"new_lake" and _place_lake_with_river(budget):
				return LAKE
			if option == &"existing_lake" and _attach_river_to_lake(budget):
				return RIVER
	return RIVER if _place_lone_river(budget) else &""


## Отдельная река: случайная длина, горизонтальная или вертикальная. false — места не нашлось.
func _place_lone_river(budget: int) -> bool:
	if budget < RIVER_LENGTH_MIN:
		return false
	for attempt in PLACE_ATTEMPTS:
		var dir: Vector2i = [Vector2i.RIGHT, Vector2i.DOWN][_rng.randi_range(0, 1)]
		var start := _random_cell()
		var river := _line(start, dir, _random_river_length(budget))
		if _fits(river, RIVER, []):
			_add(RIVER, river)
			return true
	return false


## Отдельное озеро с зазором 3 клетки до всего остального. false — места не нашлось.
func _place_lake(budget: int) -> bool:
	if budget < LAKE_SIZE_MIN * LAKE_SIZE_MIN:
		return false
	for attempt in PLACE_ATTEMPTS:
		var lake := _rect(_random_cell(), _random_lake_size(budget))
		if _fits(lake, LAKE, []):
			_add(LAKE, lake)
			return true
	return false


## Новое озеро и река, которая упирается в него концом.
func _place_lake_with_river(budget: int) -> bool:
	if budget < LAKE_SIZE_MIN * LAKE_SIZE_MIN + RIVER_LENGTH_MIN:
		return false
	for attempt in PLACE_ATTEMPTS:
		var size := _random_lake_size(budget - RIVER_LENGTH_MIN)
		var origin := _random_cell()
		var lake := _rect(origin, size)
		var side: Vector2i = Grid.DIRECTIONS[_rng.randi_range(0, 3)]
		var river := _river_from_side(origin, size, side, _random_river_length(budget - size.x * size.y))
		if _fits(lake, LAKE, []) and _fits(river, RIVER, []):
			var lake_index := _add(LAKE, lake)
			var river_index := _add(RIVER, river, [lake_index])
			objects[lake_index]["links"].append(river_index)
			objects[lake_index]["river_sides"].append(side)
			return true
	return false


## Вторая река к озеру: только со стороны, соседней с той, где уже есть река
## (не с противоположной и не с той же). false — места не нашлось.
func _attach_river_to_lake(budget: int) -> bool:
	if budget < RIVER_LENGTH_MIN:
		return false
	var lakes := _lakes_open_for_river()
	for attempt in PLACE_ATTEMPTS:
		var lake_index: int = lakes[_rng.randi_range(0, lakes.size() - 1)]
		var lake: Dictionary = objects[lake_index]
		var taken: Vector2i = lake["river_sides"][0]
		var side := Vector2i(taken.y, taken.x) * (1 if _rng.randf() < 0.5 else -1)  # перпендикулярная сторона
		var origin: Vector2i = lake["origin"]
		var size: Vector2i = lake["size"]
		var river := _river_from_side(origin, size, side, _random_river_length(budget))
		if _fits(river, RIVER, [lake_index]):
			var river_index := _add(RIVER, river, [lake_index])
			lake["links"].append(river_index)
			lake["river_sides"].append(side)
			return true
	return false


## Индексы озёр, к которым можно добавить реку: на конце реки уже стоят,
## но рек у них меньше MAX_RIVERS_PER_LAKE.
func _lakes_open_for_river() -> Array[int]:
	var result: Array[int] = []
	for i in objects.size():
		var o := objects[i]
		var rivers: int = o["river_sides"].size()
		if o["kind"] == LAKE and rivers >= 1 and rivers < MAX_RIVERS_PER_LAKE:
			result.append(i)
	return result


## Лужа в случайной подходящей клетке. false — места не нашлось.
func _place_puddle() -> bool:
	for attempt in PLACE_ATTEMPTS:
		var puddle: Array[Vector2i] = [_random_cell()]
		if _fits(puddle, PUDDLE, []):
			_add(PUDDLE, puddle)
			return true
	return false


# ---------- проверка правил ----------

## Можно ли поставить объект: внутри поля, не на других препятствиях,
## не рядом со змеёй и с нужным зазором до остальных препятствий.
## ignore — индексы объектов, с которыми новый объект соединён и может касаться.
func _fits(new_cells: Array[Vector2i], kind: StringName, ignore: Array[int]) -> bool:
	for c in new_cells:
		if not Grid.in_bounds(c) or cells.has(c):
			return false
		for s in _snake_cells:
			if Grid.distance(c, s) <= SNAKE_SAFE_RADIUS:
				return false
	for c in new_cells:
		for dy in range(-MAX_GAP, MAX_GAP + 1):
			for dx in range(-MAX_GAP, MAX_GAP + 1):
				var n := Grid.wrap(c + Vector2i(dx, dy))
				if not cells.has(n) or _owner[n] in ignore:
					continue
				var need: int = maxi(GAP[kind], GAP[cells[n]])
				if Grid.distance(c, n) <= need:
					return false
	return true


# ---------- фигуры ----------

## Добавляет объект на поле и возвращает его индекс в objects.
## links — индексы объектов, с которыми он соединён.
func _add(kind: StringName, new_cells: Array[Vector2i], links: Array[int] = []) -> int:
	var index := objects.size()
	var o := {"kind": kind, "cells": new_cells, "links": links.duplicate(), "river_sides": []}
	if kind == LAKE:
		o["origin"] = new_cells[0]
		o["size"] = new_cells[-1] - new_cells[0] + Vector2i.ONE
	objects.append(o)
	for c in new_cells:
		cells[c] = kind
		_owner[c] = index
	return index


## Клетки прямой линии длиной length от start в направлении dir.
func _line(start: Vector2i, dir: Vector2i, length: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for i in length:
		result.append(start + dir * i)
	return result


## Клетки прямоугольника; первая — левый верхний угол, последняя — правый нижний.
func _rect(origin: Vector2i, size: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			result.append(origin + Vector2i(x, y))
	return result


## Река, которая начинается вплотную к стороне side озера и уходит от него.
func _river_from_side(origin: Vector2i, size: Vector2i, side: Vector2i, length: int) -> Array[Vector2i]:
	var start: Vector2i
	match side:
		Vector2i.LEFT:
			start = Vector2i(origin.x - 1, origin.y + _rng.randi_range(0, size.y - 1))
		Vector2i.RIGHT:
			start = Vector2i(origin.x + size.x, origin.y + _rng.randi_range(0, size.y - 1))
		Vector2i.UP:
			start = Vector2i(origin.x + _rng.randi_range(0, size.x - 1), origin.y - 1)
		_:
			start = Vector2i(origin.x + _rng.randi_range(0, size.x - 1), origin.y + size.y)
	return _line(start, side, length)


## Случайная клетка поля.
func _random_cell() -> Vector2i:
	return Vector2i(_rng.randi_range(0, Grid.WIDTH - 1), _rng.randi_range(0, Grid.HEIGHT - 1))


## Случайная длина реки от 2 до 7, но не больше бюджета клеток.
func _random_river_length(budget: int) -> int:
	return _rng.randi_range(RIVER_LENGTH_MIN, clampi(budget, RIVER_LENGTH_MIN, RIVER_LENGTH_MAX))


## Размер озера, который помещается в бюджет клеток.
func _random_lake_size(budget: int) -> Vector2i:
	var max_w := clampi(floori(budget / float(LAKE_SIZE_MIN)), LAKE_SIZE_MIN, LAKE_SIZE_MAX)
	var w := _rng.randi_range(LAKE_SIZE_MIN, max_w)
	var max_h := clampi(floori(float(budget) / w), LAKE_SIZE_MIN, LAKE_SIZE_MAX)
	return Vector2i(w, _rng.randi_range(LAKE_SIZE_MIN, max_h))
