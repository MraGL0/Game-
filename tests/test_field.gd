extends "res://tests/test_case.gd"
## Каждое правило генерации из ТЗ проверяется на множестве случайных полей.

## Сколько уровней проверять. К 7-му уровню все максимумы упираются в потолок.
const LEVELS := 12
## Сколько случайных полей генерировать на каждый уровень.
const SEEDS_PER_LEVEL := 15


## Клетки змеи в начале уровня: центр поля, длина 3.
func _snake() -> Array[Vector2i]:
	return Snake.new(Grid.center()).cells


## Поле для уровня level с заданным seed — каждый запуск тестов проверяет одни и те же поля.
func _generate(level: int, seed_value: int) -> Field:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var field := Field.new(rng)
	field.generate(level, _snake())
	return field


## Вызывает check(field, level, описание) для каждого из LEVELS × SEEDS_PER_LEVEL полей.
func _for_each_field(check: Callable) -> void:
	for level in range(1, LEVELS + 1):
		for s in SEEDS_PER_LEVEL:
			check.call(_generate(level, level * 1000 + s), level, "уровень %d, seed %d" % [level, s])


func test_object_counts_follow_level_limits() -> void:
	_for_each_field(func(field: Field, level: int, ctx: String) -> void:
		for rule in [[Field.PUDDLE, Field.PUDDLE_COUNT], [Field.RIVER, Field.RIVER_COUNT], [Field.LAKE, Field.LAKE_COUNT]]:
			var n := field.count(rule[0])
			assert_true(n >= rule[1]["min"], "%s: %s меньше минимума (%d)" % [ctx, rule[0], n])
			assert_true(n <= Field.max_count(rule[1], level), "%s: %s больше максимума уровня (%d)" % [ctx, rule[0], n])
	)


func test_level_maximums_grow_by_spec() -> void:
	assert_eq(Field.max_count(Field.PUDDLE_COUNT, 1), 5, "луж на 1 уровне")
	assert_eq(Field.max_count(Field.PUDDLE_COUNT, 2), 10, "луж на 2 уровне")
	assert_eq(Field.max_count(Field.PUDDLE_COUNT, 99), 30, "луж не больше 30")
	assert_eq(Field.max_count(Field.RIVER_COUNT, 1), 1, "рек на 1 уровне")
	assert_eq(Field.max_count(Field.RIVER_COUNT, 3), 3, "рек на 3 уровне")
	assert_eq(Field.max_count(Field.RIVER_COUNT, 99), 7, "рек не больше 7")
	assert_eq(Field.max_count(Field.LAKE_COUNT, 1), 1, "озёр на 1 уровне")
	assert_eq(Field.max_count(Field.LAKE_COUNT, 99), 6, "озёр не больше 6")


func test_total_cells_limit() -> void:
	_for_each_field(func(field: Field, _level: int, ctx: String) -> void:
		assert_true(field.cells.size() <= Field.MAX_CELLS, "%s: клеток %d" % [ctx, field.cells.size()])
	)


func test_no_obstacles_near_snake() -> void:
	var snake := _snake()
	_for_each_field(func(field: Field, _level: int, ctx: String) -> void:
		for c in field.cells:
			for s in snake:
				assert_true(Grid.distance(c, s) > Field.SNAKE_SAFE_RADIUS, "%s: препятствие %s рядом со змеёй" % [ctx, c])
	)


func test_shapes() -> void:
	_for_each_field(func(field: Field, _level: int, ctx: String) -> void:
		for o in field.objects:
			var cells: Array[Vector2i] = o["cells"]
			match o["kind"]:
				Field.PUDDLE:
					assert_eq(cells.size(), 1, "%s: лужа — одна клетка" % ctx)
				Field.RIVER:
					assert_true(cells.size() >= 2 and cells.size() <= 7, "%s: длина реки %d" % [ctx, cells.size()])
					var step := cells[1] - cells[0]
					assert_true(step in Grid.DIRECTIONS, "%s: река не прямая" % ctx)
					for i in range(1, cells.size()):
						assert_eq(cells[i] - cells[i - 1], step, "%s: река не прямая" % ctx)
				Field.LAKE:
					var size: Vector2i = o["size"]
					assert_true(size.x >= 2 and size.x <= 4 and size.y >= 2 and size.y <= 4, "%s: размер озера %s" % [ctx, size])
					assert_eq(cells.size(), size.x * size.y, "%s: озеро — сплошной прямоугольник" % ctx)
	)


func test_gaps_between_unlinked_obstacles() -> void:
	_for_each_field(func(field: Field, _level: int, ctx: String) -> void:
		var objs := field.objects
		for i in objs.size():
			for j in range(i + 1, objs.size()):
				if j in objs[i]["links"]:
					continue
				var need: int = maxi(Field.GAP[objs[i]["kind"]], Field.GAP[objs[j]["kind"]])
				var dist := _min_distance(objs[i]["cells"], objs[j]["cells"])
				assert_true(dist > need, "%s: %s и %s ближе %d клеток" % [ctx, objs[i]["kind"], objs[j]["kind"], need])
	)


func test_lake_rivers_touch_and_are_not_opposite() -> void:
	var found := {"lakes_with_rivers": 0}  # лямбда захватывает числа по значению, словарь — по ссылке
	_for_each_field(func(field: Field, _level: int, ctx: String) -> void:
		for o in field.objects:
			if o["kind"] != Field.LAKE or o["links"].is_empty():
				continue
			found["lakes_with_rivers"] += 1
			var sides: Array = o["river_sides"]
			assert_true(sides.size() <= 2, "%s: у озера больше двух рек" % ctx)
			if sides.size() == 2:
				assert_true(sides[0] != -sides[1] and sides[0] != sides[1], "%s: реки с противоположных сторон" % ctx)
			for river_index in o["links"]:
				var river: Array[Vector2i] = field.objects[river_index]["cells"]
				assert_eq(_min_distance(river.slice(0, 1), o["cells"]), 1, "%s: река не упирается концом в озеро" % ctx)
	)
	assert_true(found["lakes_with_rivers"] > 0, "ни одного озера на конце реки — шанс 50% не работает")


func test_canister_puddle_follows_rules() -> void:
	var field := _generate(3, 42)
	var before := field.count(Field.PUDDLE)
	assert_true(field.add_puddle(_snake()), "лужа поставлена")
	assert_eq(field.count(Field.PUDDLE), before + 1, "ровно одна новая лужа")
	var puddle: Vector2i = field.objects[-1]["cells"][0]
	for o in field.objects.slice(0, -1):
		var need: int = maxi(Field.GAP[Field.PUDDLE], Field.GAP[o["kind"]])
		assert_true(_min_distance([puddle], o["cells"]) > need, "новая лужа слишком близко к %s" % o["kind"])


## Наименьшее расстояние между любой клеткой из a и любой клеткой из b.
func _min_distance(a: Array, b: Array) -> int:
	var best := 999
	for x in a:
		for y in b:
			best = mini(best, Grid.distance(x, y))
	return best
