# GODOT 4.2+
extends Node2D

@export var click_radius: float = 64.0
@export var rotate_step_deg: float = 15.0

var _dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _drag_moved: bool = false
var _active_touch_id: int = -1

func _ready() -> void:
	add_to_group("mirror")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var mp := _screen_to_world(event.position)
			_try_start_drag(mp)
		else:
			_try_end_drag()

	if event is InputEventMouseMotion and _dragging:
		_update_drag(_screen_to_world(event.position))

	if event is InputEventScreenTouch:
		if event.pressed:
			var tp := _screen_to_world(event.position)
			if _active_touch_id == -1 and tp.distance_to(global_position) <= click_radius:
				_active_touch_id = event.index
				_try_start_drag(tp)
		else:
			if event.index == _active_touch_id:
				_active_touch_id = -1
				_try_end_drag()

	if event is InputEventScreenDrag and _dragging and event.index == _active_touch_id:
		_update_drag(_screen_to_world(event.position))


func _try_start_drag(world_pos: Vector2) -> void:
	if world_pos.distance_to(global_position) <= click_radius:
		_dragging = true
		_drag_moved = false
		_drag_offset = global_position - world_pos
		get_viewport().set_input_as_handled()


func _try_end_drag() -> void:
	if _dragging:
		_dragging = false
		get_viewport().set_input_as_handled()
		if not _drag_moved:
			rotation += deg_to_rad(rotate_step_deg)
			_request_recalc()


func _update_drag(world_pos: Vector2) -> void:
	var target_pos := _clamp_to_drag_zone(world_pos + _drag_offset)
	if target_pos.distance_to(global_position) > 0.01:
		_drag_moved = true
		global_position = target_pos
		_request_recalc()
		get_viewport().set_input_as_handled()


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_pos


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
