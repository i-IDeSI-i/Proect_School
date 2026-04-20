extends Node
## Глобальный менеджер игры (Autoload).

var current_level: int = 1
var levels_completed: Array[int] = []
var total_levels: int = 5


func complete_level(level: int) -> void:
	if level not in levels_completed:
		levels_completed.append(level)
	levels_completed.sort()
	if level < total_levels:
		current_level = level + 1


func is_level_completed(level: int) -> bool:
	return level in levels_completed


func is_level_unlocked(level: int) -> bool:
	if level <= 1:
		return true
	return is_level_completed(level - 1)


func go_to_level(level: int) -> void:
	if not is_level_unlocked(level):
		return
	current_level = level
	var path := get_level_scene_path(level)
	get_tree().change_scene_to_file(path)


func go_to_level_scene(level: int, scene_path: String) -> void:
	if not is_level_unlocked(level):
		return
	current_level = level
	get_tree().change_scene_to_file(scene_path)


func go_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/Levels/main_menu.tscn")


func go_to_level_select() -> void:
	get_tree().change_scene_to_file("res://scenes/Levels/level_select.tscn")

func go_to_about_game() -> void:
	get_tree().change_scene_to_file("res://scenes/Levels/About_game.tscn")


func get_level_scene_path(level: int) -> String:
	# Пока в проекте есть TestLevels как первый уровень.
	if level == 1:
		return "res://scenes/Levels/TestLevels.tscn"
	return "res://scenes/Levels/level_%d.tscn" % level
