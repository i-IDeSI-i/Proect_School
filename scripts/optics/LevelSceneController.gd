# GODOT 4.2+
extends Node

@export var level_id: int = 0
@export var back_button_path: NodePath
@export var go_to_level_select_on_win: bool = true
@export var win_transition_delay_sec: float = 1.0

var _won: bool = false


func _ready() -> void:
	var lm := get_node_or_null("/root/LevelManager")
	if lm != null and not lm.level_won.is_connected(_on_level_won):
		lm.level_won.connect(_on_level_won)
		lm.reset_level_state()

	if not back_button_path.is_empty():
		var btn := get_node_or_null(back_button_path)
		if btn != null and btn is BaseButton:
			var base_btn := btn as BaseButton
			if not base_btn.pressed.is_connected(_on_back_pressed):
				base_btn.pressed.connect(_on_back_pressed)


func _exit_tree() -> void:
	var lm := get_node_or_null("/root/LevelManager")
	if lm != null and lm.level_won.is_connected(_on_level_won):
		lm.level_won.disconnect(_on_level_won)


func _on_level_won() -> void:
	if _won:
		return
	_won = true
	var resolved_level_id := _resolve_level_id()
	GameManager.complete_level(resolved_level_id)
	if go_to_level_select_on_win:
		_go_to_level_select_with_delay()


func _on_back_pressed() -> void:
	GameManager.go_to_menu()


func _resolve_level_id() -> int:
	if level_id > 0:
		return level_id
	return max(1, int(GameManager.current_level))


func _go_to_level_select_deferred() -> void:
	GameManager.go_to_level_select()


func _go_to_level_select_with_delay() -> void:
	if win_transition_delay_sec <= 0.0:
		call_deferred("_go_to_level_select_deferred")
		return
	var t := get_tree().create_timer(win_transition_delay_sec)
	t.timeout.connect(func() -> void:
		GameManager.go_to_level_select()
	)
