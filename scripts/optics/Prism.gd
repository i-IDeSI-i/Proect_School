# GODOT 4.2+
extends Node2D

@export var split_angle_deg: float = 15.0
@export var click_radius: float = 64.0

var _dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group("prism")


func get_split_angle_deg() -> float:
	return split_angle_deg


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var mp := get_global_mouse_position()
			if mp.distance_to(global_position) <= click_radius:
				_dragging = true
				_drag_offset = global_position - mp
				get_viewport().set_input_as_handled()
		else:
			if _dragging:
				_dragging = false
				get_viewport().set_input_as_handled()

	if event is InputEventMouseMotion and _dragging:
		var mp2 := get_global_mouse_position()
		var target_pos := _clamp_to_drag_zone(mp2 + _drag_offset)
		if target_pos.distance_to(global_position) > 0.01:
			global_position = target_pos
			_request_recalc()
			get_viewport().set_input_as_handled()


func _request_recalc() -> void:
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
