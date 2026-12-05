extends Control
## Игровая сцена: связывает правила (Snake, Field, Prey) с вводом, таймерами и интерфейсом.

enum State { PLAYING, PAUSED, COUNTDOWN, LEVEL_CHANGE, GAME_OVER }

const BATTERY_SPEEDUP := 1.5  # батарейка ускоряет на 50%
const BATTERY_PREY := 3  # ускорение действует, пока не собрано 3 добычи
const WAIT_SECONDS := 3.0  # отсчёт после паузы и пауза между уровнями
const MAIN_MENU := "res://scenes/main_menu.tscn"

## Клавиши проверяются по физическому положению, поэтому WASD работает и в русской раскладке.
const KEY_DIRECTIONS := {
	KEY_W: Vector2i.UP,
	KEY_A: Vector2i.LEFT,
	KEY_S: Vector2i.DOWN,
	KEY_D: Vector2i.RIGHT,
}

## Скорость змеи: сколько клеток она проползает за секунду.
## Меняется в инспекторе: выделить узел Game в сцене game.tscn.
@export_range(1.0, 20.0, 0.5) var steps_per_second := 5.0

var _rng := RandomNumberGenerator.new()
var _state := State.PLAYING
var _field: Field
var _snake: Snake
var _level := 1
var _score := 0
var _required := 0
var _collected := 0
var _prey_kind: StringName
var _prey_cell := Grid.NONE
var _apple_forced := false
var _canisters_used := 0
var _inverted := false
var _blind := false
var _battery_left := 0
var _step_timer := 0.0
var _wait_timer := 0.0

@onready var _board: BoardView = %Board
@onready var _score_label: Label = %ScoreLabel
@onready var _level_label: Label = %LevelLabel
@onready var _progress_label: Label = %ProgressLabel
@onready var _dim: ColorRect = %Dim
@onready var _center_label: Label = %CenterLabel
@onready var _pause_panel: Control = %PausePanel
@onready var _game_over_panel: Control = %GameOverPanel
@onready var _result_label: Label = %ResultLabel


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

func _start_game() -> void:
	_level = 1
	_score = 0
	_start_level()


## Новое поле, змея длиной 3 в центре, смотрит вправо.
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


func _step_time() -> float:
	var speed := steps_per_second * (BATTERY_SPEEDUP if _battery_left > 0 else 1.0)
	return 1.0 / speed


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

func _spawn_prey() -> void:
	_prey_kind = Prey.next_kind(_rng, _collected, _required, _apple_forced, _canisters_used)
	_prey_cell = Prey.pick_cell(_rng, _field, _snake)
	if _prey_cell != Grid.NONE and _prey_kind == Prey.APPLE:
		_apple_forced = false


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


## Карта подобрана: 3 секунды затемнения с сообщением, потом новый уровень.
func _begin_level_change() -> void:
	_state = State.LEVEL_CHANGE
	_wait_timer = WAIT_SECONDS
	_show_overlay("Уровень %d" % (_level + 1))
	SoundManager.play("level_up")


# ---------- пауза ----------

func _on_pause_pressed() -> void:
	if _state != State.PLAYING:
		return
	_state = State.PAUSED
	_show_overlay("")
	_dim.visible = true
	_pause_panel.visible = true
	SoundManager.play("pause_open")


func _on_continue_pressed() -> void:
	_pause_panel.visible = false
	_state = State.COUNTDOWN
	_wait_timer = WAIT_SECONDS
	_show_overlay(str(ceili(WAIT_SECONDS)))
	SoundManager.play("resume")


func _on_exit_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU)


# ---------- конец игры ----------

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

## Затемняет поле и пишет text по центру. Пустой text — убрать затемнение и окна.
func _show_overlay(text: String) -> void:
	_pause_panel.visible = false
	_game_over_panel.visible = false
	_dim.visible = text != ""
	_center_label.visible = text != ""
	_center_label.text = text


func _update_hud() -> void:
	_score_label.text = "Счёт: %d" % _score
	_level_label.text = "Уровень %d" % _level
	_progress_label.text = "Добыча: %d/%d" % [_collected, _required]


func _update_board() -> void:
	_board.field = _field
	_board.snake = _snake
	_board.prey_kind = _prey_kind
	_board.prey_cell = _prey_cell
	_board.blind = _blind
	_board.queue_redraw()
