extends RefCounted
## Базовый класс набора тестов. Методы, имя которых начинается с test_,
## запускает tests/run_tests.gd. Проверки копят ошибки, а не останавливают тест.

## Сообщения о проваленных проверках текущего теста. Пустой список — тест прошёл.
var failures: Array[String] = []
## Дерево сцен. Его задаёт запускатель; нужно тестам, которые запускают настоящую сцену.
var tree: SceneTree


## Проверка условия. Если condition ложно, записывает message в failures.
func assert_true(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


## Проверка равенства. Если actual != expected, записывает ожидаемое и полученное значения.
func assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		failures.append("%s: ожидалось %s, получено %s" % [message, expected, actual])
