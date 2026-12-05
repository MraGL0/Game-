extends "res://tests/test_case.gd"
## Тесты рекорда. Работают с отдельным файлом, чтобы не трогать настоящий рекорд игрока.

## Временный файл рекорда для тестов. Удаляется после каждого теста.
const TEST_PATH := "user://test_record.save"


## Создаёт Records, который читает и пишет TEST_PATH.
## fresh = true сначала удаляет файл: рекорд начинается с нуля.
func _make_records(fresh := true) -> Node:
	if fresh:
		DirAccess.remove_absolute(TEST_PATH)
	var records: Node = load("res://scripts/records.gd").new()
	records.save_path = TEST_PATH
	records.load_best()
	return records


func test_new_record_is_saved_and_loaded() -> void:
	var records := _make_records()
	assert_true(records.submit(12), "12 больше пустого рекорда")
	var again := _make_records(false)
	assert_eq(again.best, 12, "рекорд прочитан из файла")
	records.free()
	again.free()
	DirAccess.remove_absolute(TEST_PATH)


func test_lower_or_equal_score_is_not_a_record() -> void:
	var records := _make_records()
	records.submit(10)
	assert_true(not records.submit(10), "равный счёт — не рекорд")
	assert_true(not records.submit(3), "меньший счёт — не рекорд")
	assert_eq(records.best, 10, "рекорд не изменился")
	records.free()
	DirAccess.remove_absolute(TEST_PATH)
