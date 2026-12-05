extends "res://tests/test_case.gd"
## Тесты игровой сцены целиком: сцена создаётся и добавляется в дерево,
## а время «прокручивается» прямым вызовом _process.


## Создаёт игровую сцену и добавляет её в дерево — срабатывает _ready, начинается игра.
func _make_game() -> Node:
	var game: Node = load("res://scenes/game.tscn").instantiate()
	tree.root.add_child(game)
	return game


func test_default_speed_is_five_steps_per_second() -> void:
	var game := _make_game()
	assert_eq(game.steps_per_second, 5.0, "скорость по умолчанию")
	assert_true(is_equal_approx(game._step_time(), 0.2), "шаг раз в 0,2 с")
	game._battery_left = 3
	assert_true(is_equal_approx(game._step_time(), 0.2 / 1.5), "батарейка ускоряет на 50%")
	game.free()


func test_battery_does_not_carry_over_to_next_level() -> void:
	var game := _make_game()
	game._battery_left = 2
	game._begin_level_change()
	game._process(game.WAIT_SECONDS + 0.1)
	assert_eq(game._level, 2, "уровень сменился")
	assert_eq(game._battery_left, 0, "ускорение снято")
	assert_true(is_equal_approx(game._step_time(), 0.2), "скорость обычная")
	game.free()


func test_new_level_resets_snake_to_center() -> void:
	var game := _make_game()
	game._snake.grow(5)
	game._begin_level_change()
	game._process(game.WAIT_SECONDS + 0.1)
	assert_eq(game._snake.length(), 3, "длина 3")
	assert_eq(game._snake.head(), Grid.center(), "голова в центре")
	assert_eq(game._snake.direction, Vector2i.RIGHT, "смотрит вправо")
	game.free()
