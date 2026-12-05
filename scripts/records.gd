extends Node
## Автозагрузка Records: лучший счёт, который показывается в главном меню.
##
## Подключена в project.godot (раздел autoload), поэтому доступна из любого
## скрипта как Records. Рекорд хранится в файле user://record.save одним
## 32-битным числом. Папка user:// своя у каждой игры в системе пользователя
## (на macOS — ~/Library/Application Support/Godot/app_userdata/Питон).

## Файл, где хранится рекорд.
const DEFAULT_PATH := "user://record.save"

## Лучший счёт. 0, если рекорда ещё нет.
var best := 0
## Путь к файлу рекорда. Тесты подменяют его, чтобы не трогать настоящий рекорд.
var save_path := DEFAULT_PATH


## Читает рекорд при запуске игры.
func _ready() -> void:
	load_best()


## Читает рекорд из файла. Если файла нет или он не открылся, рекорд 0.
func load_best() -> void:
	best = 0
	if not FileAccess.file_exists(save_path):
		return
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f:
		best = f.get_32()


## Запоминает счёт, если он больше рекорда, и сразу сохраняет его в файл.
## Возвращает true, если это новый рекорд. Равный счёт рекордом не считается.
func submit(score: int) -> bool:
	if score <= best:
		return false
	best = score
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_32(best)
	return true
