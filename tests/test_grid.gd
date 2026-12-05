extends "res://tests/test_case.gd"


func test_wrap_moves_cell_through_edges() -> void:
	assert_eq(Grid.wrap(Vector2i(-1, 0)), Vector2i(Grid.WIDTH - 1, 0), "левый край")
	assert_eq(Grid.wrap(Vector2i(Grid.WIDTH, 3)), Vector2i(0, 3), "правый край")
	assert_eq(Grid.wrap(Vector2i(5, -1)), Vector2i(5, Grid.HEIGHT - 1), "верхний край")
	assert_eq(Grid.wrap(Vector2i(5, Grid.HEIGHT)), Vector2i(5, 0), "нижний край")


func test_distance_counts_diagonals_and_edges() -> void:
	assert_eq(Grid.distance(Vector2i(3, 3), Vector2i(4, 4)), 1, "диагональный сосед")
	assert_eq(Grid.distance(Vector2i(3, 3), Vector2i(6, 4)), 3, "три клетки по горизонтали")
	assert_eq(Grid.distance(Vector2i(0, 0), Vector2i(Grid.WIDTH - 1, 0)), 1, "соседи через край")


func test_delta_takes_short_way_through_edge() -> void:
	assert_eq(Grid.delta(Vector2i(Grid.WIDTH - 1, 0), Vector2i(0, 0)), Vector2i.RIGHT, "вправо через край")
	assert_eq(Grid.delta(Vector2i(0, 0), Vector2i(0, Grid.HEIGHT - 1)), Vector2i.UP, "вверх через край")


func test_field_size_matches_spec() -> void:
	assert_eq(Grid.WIDTH, 20, "ширина поля по ТЗ")
	assert_eq(Grid.HEIGHT, 25, "длина поля по ТЗ")
