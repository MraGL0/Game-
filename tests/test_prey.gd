extends "res://tests/test_case.gd"


## Генератор случайных чисел с заданным seed: результат теста не зависит от случайности.
func _rng(seed_value: int = 1) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_last_is_map_and_penultimate_is_apple() -> void:
	var rng := _rng()
	for i in 200:
		assert_eq(Prey.next_kind(rng, 9, 10, false, 0), Prey.MAP, "последняя добыча")
		assert_eq(Prey.next_kind(rng, 8, 10, false, 0), Prey.APPLE, "предпоследняя добыча")


func test_apple_after_poison_or_eye() -> void:
	var rng := _rng()
	for i in 200:
		assert_eq(Prey.next_kind(rng, 2, 10, true, 0), Prey.APPLE, "яблоко после яда или глаза")


func test_map_never_appears_early() -> void:
	var rng := _rng()
	for i in 2000:
		assert_true(Prey.next_kind(rng, 0, 10, false, 0) != Prey.MAP, "карта раньше времени")


func test_chances_match_spec() -> void:
	var rng := _rng(7)
	var counts := {}
	var rolls := 20000
	for i in rolls:
		var kind := Prey.next_kind(rng, 0, 50, false, 0)
		counts[kind] = counts.get(kind, 0) + 1
	for kind in Prey.CHANCES:
		var percent: float = 100.0 * counts.get(kind, 0) / rolls
		assert_true(absf(percent - Prey.CHANCES[kind]) < 1.5, "%s: %.1f%% вместо %d%%" % [kind, percent, Prey.CHANCES[kind]])


func test_no_more_than_three_canisters() -> void:
	var rng := _rng()
	for i in 2000:
		assert_true(Prey.next_kind(rng, 0, 50, false, Prey.CANISTER_LIMIT) != Prey.CANISTER, "четвёртая канистра")


func test_burger_growth() -> void:
	assert_eq(Prey.burger_growth(40), 5, "длина 40 — ещё +5")
	assert_eq(Prey.burger_growth(41), 2, "длина больше 40 — +2")


func test_required_count_by_level() -> void:
	var rng := _rng()
	for i in 300:
		var l1 := Prey.required_for_level(rng, 1)
		assert_true(l1 >= 10 and l1 <= 15, "уровень 1: %d" % l1)
		var l2 := Prey.required_for_level(rng, 2)
		assert_true(l2 >= 15 and l2 <= 25, "уровень 2: %d" % l2)
		var l20 := Prey.required_for_level(rng, 20)
		assert_eq(l20, 50, "уровень 20 упирается в максимум 50")


func test_cell_is_free_reachable_and_not_in_pocket() -> void:
	for s in 30:
		var rng := _rng(s)
		var field := Field.new(rng)
		var snake := Snake.new(Grid.center())
		field.generate(6, snake.cells)
		var cell := Prey.pick_cell(rng, field, snake)
		assert_true(cell != Grid.NONE, "клетка найдена")
		assert_true(not field.has_obstacle(cell) and not snake.occupies(cell), "клетка свободна")
		assert_true(Prey._reachable_from(snake.head(), field).has(cell), "до клетки можно доползти")
		assert_true(Prey._obstacle_neighbors(cell, field) < 3, "вокруг меньше трёх препятствий")


func test_unreachable_area_is_skipped() -> void:
	# Змея заперта в коридоре из препятствий: добыча может быть только в нём.
	var field := Field.new(_rng())
	for x in Grid.WIDTH:
		field.cells[Vector2i(x, 4)] = Field.RIVER
		field.cells[Vector2i(x, 8)] = Field.RIVER
	var snake := Snake.new(Vector2i(5, 6))
	for s in 50:
		var cell := Prey.pick_cell(_rng(s), field, snake)
		assert_true(cell.y > 4 and cell.y < 8, "добыча вне коридора: %s" % cell)
