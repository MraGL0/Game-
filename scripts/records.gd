extends Node
## Автозагрузка Records: лучший счёт, который показывается в главном меню.

const DEFAULT_PATH := "user://record.save"

var best := 0
var save_path := DEFAULT_PATH  # тесты подменяют путь, чтобы не трогать настоящий рекорд


func _ready() -> void:
	load_best()


func load_best() -> void:
	best = 0
	if not FileAccess.file_exists(save_path):
		return
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f:
		best = f.get_32()


## Запоминает счёт, если он больше рекорда. Возвращает true, если это новый рекорд.
func submit(score: int) -> bool:
	if score <= best:
		return false
	best = score
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_32(best)
	return true
