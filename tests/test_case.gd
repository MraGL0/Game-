extends RefCounted
## Базовый класс набора тестов. Методы, имя которых начинается с test_,
## запускает tests/run_tests.gd. Проверки копят ошибки, а не останавливают тест.

var failures: Array[String] = []
var tree: SceneTree  ## дерево сцен — нужно тестам, которые запускают настоящую сцену


func assert_true(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		failures.append("%s: ожидалось %s, получено %s" % [message, expected, actual])
