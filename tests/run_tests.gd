extends SceneTree
## Запуск всех тестов:
##   godot --headless --path . --script res://tests/run_tests.gd
## Код выхода 0 — все тесты прошли, 1 — есть падения.

const SUITES := [
	"res://tests/test_grid.gd",
	"res://tests/test_snake.gd",
	"res://tests/test_records.gd",
	"res://tests/test_field.gd",
	"res://tests/test_prey.gd",
]


func _initialize() -> void:
	var passed := 0
	var failed := 0
	for path in SUITES:
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			failed += 1
			print("FAIL %s: набор не загрузился (ошибка в скрипте)" % path.get_file())
			continue
		var suite: RefCounted = script.new()
		for method in suite.get_method_list():
			var test_name: String = method["name"]
			if not test_name.begins_with("test_"):
				continue
			suite.failures.clear()
			suite.call(test_name)
			if suite.failures.is_empty():
				passed += 1
			else:
				failed += 1
				print("FAIL %s::%s" % [path.get_file(), test_name])
				for f in suite.failures:
					print("    ", f)
	print("Тесты: %d прошло, %d упало" % [passed, failed])
	quit(1 if failed > 0 else 0)
