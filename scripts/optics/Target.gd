# GODOT 4.2+
extends Node2D

signal target_hit()

@export var glow_color: Color = Color(2.55, 2.50, 2.21, 0.5)

var _lit: bool = false
var _base_modulate: Color = Color.WHITE


func _ready() -> void:
	add_to_group("target")
	_base_modulate = modulate
	var lm := get_node_or_null("/root/LevelManager")
	if lm != null:
		lm.register_target(self)


func light_hit() -> void:
	# Вызывается LightSource при попадании луча.
	set_lit_state(true)


func set_lit_state(is_lit: bool) -> void:
	if _lit == is_lit:
		return
	_lit = is_lit
	if _lit:
		modulate = glow_color
		target_hit.emit()
	else:
		modulate = _base_modulate


func reset_lit() -> void:
	set_lit_state(false)
