extends Control
## Игровая сцена: связывает правила (Snake, Field, Prey) с вводом, таймерами и интерфейсом.
##
## Сцена работает как конечный автомат (см. [enum State]). Каждый кадр [method _process]
## смотрит на текущее состояние: в PLAYING двигает змею по таймеру, в COUNTDOWN
## и LEVEL_CHANGE отсчитывает секунды, в PAUSED и GAME_OVER ничего не делает.
## Узлы интерфейса описаны в scenes/game.tscn и находятся по уникальным именам (%Имя).

## Состояния игры.
enum State {
	## Змея ползёт.
	PLAYING,
	## Открыто окно паузы.
	PAUSED,
	## Отсчёт 3-2-1 после «Продолжить».
	COUNTDOWN,
	## 3 секунды между уровнями.
	LEVEL_CHANGE,
	## Открыто окно конца игры.
	GAME_OVER,
}

## Во сколько раз батарейка ускоряет змею (1.5 — на 50%).
const BATTERY_SPEEDUP := 1.5
## Сколько добычи нужно собрать после батарейки, чтобы ускорение закончилось.
const BATTERY_PREY := 3
## Длительность отсчёта после паузы и паузы между уровнями, в секундах.
const WAIT_SECONDS := 3.0
## Сцена, куда ведут кнопки «Выйти».
const MAIN_MENU := "res://scenes/main_menu.tscn"
## Клавиша → направление. Клавиши проверяются по физическому положению
## (physical_keycode), поэтому WASD работает и в русской раскладке.
const KEY_DIRECTIONS := {
	KEY_W: Vector2i.UP,
	KEY_A: Vector2i.LEFT,
	KEY_S: Vector2i.DOWN,
	KEY_D: Vector2i.RIGHT,
}

## Скорость змеи: сколько клеток она проползает за секунду.
## Меняется в инспекторе: выделить узел Game в сцене game.tscn.
@export_range(1.0, 20.0, 0.5) var steps_per_second := 5.0

## Генератор случайных чисел для поля и добычи. Один на всю игру,
## чтобы при отладке можно было задать seed и повторить партию.
var _rng := RandomNumberGenerator.new()
## Текущее состояние игры.
var _state := State.PLAYING
## Препятствия текущего уровня.
var _field: Field
## Змея текущего уровня.
var _snake: Snake
## Номер уровня, начиная с 1.
var _level := 1
## Счёт: +1 за каждую добычу. Сохраняется между уровнями.
var _score := 0
## Сколько добычи нужно собрать на этом уровне (вместе с картой).
var _required := 0
## Сколько добычи уже собрано на этом уровне.
var _collected := 0
## Вид добычи, которая сейчас лежит на поле (константа из Prey).
var _prey_kind: StringName
## Клетка, где лежит добыча, или Grid.NONE, если её пока нет.
var _prey_cell := Grid.NONE
## true после яда или глаза: следующая добыча обязательно будет яблоком.
var _apple_forced := false
## Сколько канистр появилось на этом уровне (не больше Prey.CANISTER_LIMIT).
var _canisters_used := 0
## Действует яд: управление перевёрнуто.
var _inverted := false
## Действует глаз: видно только клетки рядом с головой и добычу.
var _blind := false
## Сколько добычи осталось собрать до конца ускорения от батарейки. 0 — ускорения нет.
var _battery_left := 0
## Накопленное время с последнего шага змеи, в секундах.
var _step_timer := 0.0
## Сколько секунд осталось в отсчёте или паузе между уровнями.
var _wait_timer := 0.0

## Поле с препятствиями, змеёй и добычей.
@onready var _board: BoardView = %Board
## «Счёт: N» над полем.
@onready var _score_label: Label = %ScoreLabel
## «Уровень N» над полем.
@onready var _level_label: Label = %LevelLabel
## «Добыча: собрано/нужно» над полем.
@onready var _progress_label: Label = %ProgressLabel
## Полупрозрачное затемнение поверх поля.
@onready var _dim: ColorRect = %Dim
## Крупная надпись по центру поля: цифры отсчёта или «Уровень N».
@onready var _center_label: Label = %CenterLabel
## Окно «Пауза» с кнопками «Продолжить» и «Выйти».
@onready var _pause_panel: Control = %PausePanel
## Окно «Игра окончена» с итогом и кнопками «Заново» и «Выйти».
@onready var _game_over_panel: Control = %GameOverPanel
## Итог в окне конца игры: «Счёт: N» или «Новый рекорд: N».
@onready var _result_label: Label = %ResultLabel


## Подключает кнопки, включает музыку и начинает игру с первого уровня.
func _ready() -> void:
	_rng.randomize()
	_field = Field.new(_rng)
	%PauseButton.pressed.connect(_on_pause_pressed)
	%ContinueButton.pressed.connect(_on_continue_pressed)
	%PauseExitButton.pressed.connect(_on_exit_pressed)
	%RestartButton.pressed.connect(_start_game)
	%GameOverExitButton.pressed.connect(_on_exit_pressed)
	SoundManager.play_music("music_game")
	_start_game()


# ---------- игра и уровни ----------

## Новая игра: уровень 1, счёт 0. Вызывается при запуске сцены и кнопкой «Заново».
func _start_game() -> void:
	_level = 1
	_score = 0
	_start_level()


## Новый уровень: змея длиной 3 в центре смотрит вправо, новое поле,
## новое количество нужной добычи. Все эффекты добычи снимаются.
func _start_level() -> void:
	_snake = Snake.new(Grid.center())
	_field.generate(_level, _snake.cells)
	_required = Prey.required_for_level(_rng, _level)
	_collected = 0
	_canisters_used = 0
	_apple_forced = false
	_inverted = false
	_blind = false
	_battery_left = 0  # эффекты добычи не переходят на следующий уровень
	_step_timer = 0.0
	_spawn_prey()
	_show_overlay("")
	_state = State.PLAYING
	_update_hud()
	_update_board()


## Главный цикл: вызывается Godot каждый кадр, delta — секунды с прошлого кадра.
## В PLAYING копит время и делает шаг змеи каждые [method _step_time] секунд.
## Цикл while нужен на случай долгого кадра: тогда за кадр делается несколько шагов.
func _process(delta: float) -> void:
	match _state:
		State.PLAYING:
			_step_timer += delta
			while _step_timer >= _step_time() and _state == State.PLAYING:
				_step_timer -= _step_time()
				_step()
		State.COUNTDOWN:
			_wait_timer -= delta
			if _wait_timer > 0.0:
				_center_label.text = str(ceili(_wait_timer))
			else:
				_show_overlay("")
				_step_timer = 0.0
				_state = State.PLAYING
		State.LEVEL_CHANGE:
			_wait_timer -= delta
			if _wait_timer <= 0.0:
				_level += 1
				_start_level()


## Сколько секунд между шагами змеи. С батарейкой шаги в 1,5 раза чаще.
func _step_time() -> float:
	var speed := steps_per_second * (BATTERY_SPEEDUP if _battery_left > 0 else 1.0)
	return 1.0 / speed


## Один шаг змеи: проверка столкновений, движение, поедание добычи, перерисовка.
func _step() -> void:
	if _prey_cell == Grid.NONE:
		_spawn_prey()  # в прошлый раз места не нашлось — пробуем снова
	var next := _snake.next_head()
	if _field.has_obstacle(next) or _snake.hits_itself(next):
		_game_over()
		return
	_snake.move()
	if next == _prey_cell:
		_eat()
	_update_board()


# ---------- добыча ----------

## Выбирает вид следующей добычи и клетку для неё по правилам из Prey.
## Флаг «нужно яблоко» снимается, только когда яблоко действительно появилось.
func _spawn_prey() -> void:
	_prey_kind = Prey.next_kind(_rng, _collected, _required, _apple_forced, _canisters_used)
	_prey_cell = Prey.pick_cell(_rng, _field, _snake)
	if _prey_cell != Grid.NONE and _prey_kind == Prey.APPLE:
		_apple_forced = false


## Змея съела добычу: +1 к счёту, рост, эффект добычи, звук.
## После карты начинается переход на новый уровень, после остальной добычи появляется следующая.
func _eat() -> void:
	var kind := _prey_kind
	_prey_cell = Grid.NONE
	_score += 1
	_collected += 1
	if _battery_left > 0 and kind != Prey.BATTERY:
		_battery_left -= 1
	var growth := 1
	match kind:
		Prey.APPLE:
			_inverted = false
			_blind = false
		Prey.BATTERY:
			_battery_left = BATTERY_PREY
		Prey.CANISTER:
			_canisters_used += 1
			_field.add_puddle(_snake.cells)
		Prey.POISON:
			_inverted = true
			_apple_forced = true
		Prey.EYE:
			_blind = true
			_apple_forced = true
		Prey.BURGER:
			growth = Prey.burger_growth(_snake.length() + _snake.growth)
	_snake.grow(growth)
	_play_eat_sound(kind)
	_update_hud()
	if kind == Prey.MAP:
		_begin_level_change()
	else:
		_spawn_prey()


## Звук поедания: своё для яблока, карты, «плохой» добычи (яд, глаз) и остальной.
func _play_eat_sound(kind: StringName) -> void:
	match kind:
		Prey.APPLE:
			SoundManager.play("eat_apple")
		Prey.MAP:
			SoundManager.play("eat_map")
		Prey.POISON, Prey.EYE:
			SoundManager.play("eat_bad")
		_:
			SoundManager.play("eat_special")


## Карта подобрана: 3 секунды затемнения с сообщением, потом новый уровень
## (его запускает [method _process], когда таймер дойдёт до нуля).
func _begin_level_change() -> void:
	_state = State.LEVEL_CHANGE
	_wait_timer = WAIT_SECONDS
	_show_overlay("Уровень %d" % (_level + 1))
	SoundManager.play("level_up")


# ---------- пауза ----------

## Кнопка «Пауза» или Esc: останавливает игру и показывает окно паузы.
## Работает только во время игры, иначе ничего не делает.
func _on_pause_pressed() -> void:
	if _state != State.PLAYING:
		return
	_state = State.PAUSED
	_show_overlay("")
	_dim.visible = true
	_pause_panel.visible = true
	SoundManager.play("pause_open")


## Кнопка «Продолжить»: закрывает окно и запускает отсчёт 3-2-1 до продолжения игры.
func _on_continue_pressed() -> void:
	_pause_panel.visible = false
	_state = State.COUNTDOWN
	_wait_timer = WAIT_SECONDS
	_show_overlay(str(ceili(WAIT_SECONDS)))
	SoundManager.play("resume")


## Кнопки «Выйти» в окнах паузы и конца игры: переход в главное меню.
func _on_exit_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU)


# ---------- конец игры ----------

## Змея врезалась: игра останавливается, счёт отправляется в Records.
## Если это новый рекорд, вместо «Счёт» пишется «Новый рекорд».
func _game_over() -> void:
	_state = State.GAME_OVER
	SoundManager.play("death")
	if Records.submit(_score):
		_result_label.text = "Новый рекорд: %d" % _score
	else:
		_result_label.text = "Счёт: %d" % _score
	_show_overlay("")
	_dim.visible = true
	_game_over_panel.visible = true


# ---------- ввод ----------

## Нажатия клавиш, которые не забрал интерфейс. WASD поворачивают змею
## (при яде — в обратную сторону), Esc ставит паузу. Повторы при зажатой клавише игнорируются.
func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or _state != State.PLAYING:
		return
	if key.physical_keycode == KEY_ESCAPE:
		_on_pause_pressed()
	elif KEY_DIRECTIONS.has(key.physical_keycode):
		var dir: Vector2i = KEY_DIRECTIONS[key.physical_keycode]
		_snake.turn(-dir if _inverted else dir)
	else:
		return
	get_viewport().set_input_as_handled()


# ---------- интерфейс ----------

## Затемняет поле и пишет text по центру. Пустой text — убрать затемнение и закрыть окна.
func _show_overlay(text: String) -> void:
	_pause_panel.visible = false
	_game_over_panel.visible = false
	_dim.visible = text != ""
	_center_label.visible = text != ""
	_center_label.text = text


## Обновляет надписи над полем: счёт, уровень, прогресс.
func _update_hud() -> void:
	_score_label.text = "Счёт: %d" % _score
	_level_label.text = "Уровень %d" % _level
	_progress_label.text = "Добыча: %d/%d" % [_collected, _required]


## Передаёт полю актуальное состояние и просит Godot перерисовать его в следующем кадре.
func _update_board() -> void:
	_board.field = _field
	_board.snake = _snake
	_board.prey_kind = _prey_kind
	_board.prey_cell = _prey_cell
	_board.blind = _blind
	_board.queue_redraw()
