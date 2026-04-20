# GODOT 4.2+
extends Node2D

@export var follow_strength: float = 1.0 # 1.0 = мгновенно, <1.0 = "пружинка"
@export var click_radius: float = 64.0

var _dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _output_direction: Vector2 = Vector2.RIGHT


func _ready() -> void:
	add_to_group("distributor")


func get_output_direction() -> Vector2:
	return _output_direction


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var mp := get_global_mouse_position()
			if mp.distance_to(global_position) <= click_radius:
				_dragging = true
				_drag_offset = global_position - mp
				get_viewport().set_input_as_handled()
				_update_aim_and_emit()
		else:
			if _dragging:
				_dragging = false
				get_viewport().set_input_as_handled()

	if event is InputEventMouseMotion and _dragging:
		var mp2 := get_global_mouse_position()
		var desired_pos := _clamp_to_drag_zone(mp2 + _drag_offset)
		if follow_strength >= 1.0:
			global_position = desired_pos
		else:
			global_position = global_position.lerp(desired_pos, clampf(follow_strength, 0.01, 1.0))
		get_viewport().set_input_as_handled()
		_update_aim_and_emit()


func _update_aim_and_emit() -> void:
	var mp := get_global_mouse_position()
	var d := mp - global_position
	if d.length() > 0.001:
		_output_direction = d.normalized()
		rotation = _output_direction.angle()
	var lm := get_node_or_null("/root/LevelManager")
	if lm != null:
		lm.request_recalc()


func _clamp_to_drag_zone(target: Vector2) -> Vector2:
	var zones := get_tree().get_nodes_in_group("drag_zone")
	if zones.is_empty():
		return target
	var zone := zones[0]
	if zone != null and zone.has_method("clamp_point"):
		return zone.call("clamp_point", target) as Vector2
	return target
