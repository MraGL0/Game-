extends SceneTree
## Запускатель тестов. Запуск всех тестов:
##   godot --headless --path . --script res://tests/run_tests.gd
## Код выхода 0 — все тесты прошли, 1 — есть падения.
##
## Тест считается упавшим, если не прошла проверка assert_* или если во время
## теста случилась ошибка скрипта (её ловит ErrorCounter).

## Наборы тестов, которые запускаются по порядку.
const SUITES := [
	"res://tests/test_grid.gd",
	"res://tests/test_snake.gd",
	"res://tests/test_records.gd",
	"res://tests/test_field.gd",
	"res://tests/test_prey.gd",
	"res://tests/test_game.gd",
]


## Считает ошибки, которые Godot пишет в журнал. Ошибка скрипта прерывает
## функцию теста, и оставшиеся проверки не выполняются — без этого счётчика
## такой тест выглядел бы пройденным.
class ErrorCounter:
	extends Logger
	## Сколько ошибок записано с момента подключения.
	var count := 0

	## Godot вызывает этот метод при каждой ошибке. Аргументы не нужны — только считаем.
	func _log_error(_function: String, _file: String, _line: int, _code: String,
			_rationale: String, _editor_notify: bool, _error_type: int,
			_script_backtraces: Array[ScriptBacktrace]) -> void:
		count += 1


## Godot вызывает эту функцию при запуске с --script. Запускает все тесты
## всех наборов, печатает упавшие и итог, выходит с кодом 0 или 1.
func _initialize() -> void:
	await process_frame  # до первого кадра узлы в дереве не получают _ready
	var errors := ErrorCounter.new()
	OS.add_logger(errors)
	var passed := 0
	var failed := 0
	for path in SUITES:
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			failed += 1
			print("FAIL %s: набор не загрузился (ошибка в скрипте)" % path.get_file())
			continue
		var suite: RefCounted = script.new()
		suite.tree = self
		for method in suite.get_method_list():
			var test_name: String = method["name"]
			if not test_name.begins_with("test_"):
				continue
			suite.failures.clear()
			var errors_before := errors.count
			suite.call(test_name)
			if errors.count > errors_before:
				suite.failures.append("во время теста произошла ошибка скрипта (см. выше)")
			if suite.failures.is_empty():
				passed += 1
			else:
				failed += 1
				print("FAIL %s::%s" % [path.get_file(), test_name])
				for f in suite.failures:
					print("    ", f)
	OS.remove_logger(errors)
	print("Тесты: %d прошло, %d упало" % [passed, failed])
	quit(1 if failed > 0 else 0)
