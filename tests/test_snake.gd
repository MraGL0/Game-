extends "res://tests/test_case.gd"


func test_starts_with_three_cells_facing_right() -> void:
	var s := Snake.new(Vector2i(10, 12))
	assert_eq(s.length(), 3, "длина при старте")
	assert_eq(s.cells, [Vector2i(10, 12), Vector2i(9, 12), Vector2i(8, 12)] as Array[Vector2i], "тело тянется влево от головы")
	assert_eq(s.direction, Vector2i.RIGHT, "смотрит вправо")


func test_moves_forward_keeping_length() -> void:
	var s := Snake.new(Vector2i(10, 12))
	s.move()
	assert_eq(s.head(), Vector2i(11, 12), "голова сдвинулась")
	assert_eq(s.length(), 3, "длина не изменилась")


func test_cannot_reverse() -> void:
	var s := Snake.new(Vector2i(10, 12))
	s.turn(Vector2i.LEFT)
	assert_eq(s.direction, Vector2i.RIGHT, "разворот назад игнорируется")
	s.turn(Vector2i.UP)
	assert_eq(s.direction, Vector2i.UP, "поворот налево разрешён")


func test_two_quick_turns_cannot_reverse_into_itself() -> void:
	# Вверх и сразу влево за один шаг: «влево» — разворот относительно
	# последнего реального движения (вправо), его нужно отклонить.
	var s := Snake.new(Vector2i(10, 12))
	s.turn(Vector2i.UP)
	s.turn(Vector2i.LEFT)
	assert_eq(s.direction, Vector2i.UP, "второй поворот не разворачивает змею")


func test_grows_by_given_amount() -> void:
	var s := Snake.new(Vector2i(10, 12))
	s.grow(5)
	for i in 6:
		s.move()
	assert_eq(s.length(), 8, "3 + 5 клеток")


func test_wraps_through_edge() -> void:
	var s := Snake.new(Vector2i(Grid.WIDTH - 1, 0))
	s.move()
	assert_eq(s.head(), Vector2i(0, 0), "вылезла с другой стороны")


func test_tail_is_not_an_obstacle_unless_growing() -> void:
	var s := Snake.new(Vector2i(10, 12), Vector2i.RIGHT, 4)
	var tail := s.cells[-1]
	assert_true(not s.hits_itself(tail), "хвост уползёт — врезаться в него нельзя")
	s.grow(1)
	assert_true(s.hits_itself(tail), "растущая змея хвост не убирает")
	assert_true(s.hits_itself(s.cells[1]), "в тело врезаться можно")
