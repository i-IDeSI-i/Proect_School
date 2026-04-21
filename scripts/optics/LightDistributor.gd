# GODOT 4.2+
extends Node2D

@export var follow_strength: float = 1.0 # 1.0 = мгновенно, <1.0 = "пружинка"
@export var click_radius: float = 64.0

var _dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _output_direction: Vector2 = Vector2.RIGHT
var _active_touch_id: int = -1


func _ready() -> void:
	add_to_group("distributor")


func get_output_direction() -> Vector2:
	return _output_direction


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


func _update_aim_and_emit(pointer_world_pos: Vector2) -> void:
	var d := pointer_world_pos - global_position
	if d.length() > 0.001:
		_output_direction = d.normalized()
		rotation = _output_direction.angle()
	var lm := get_node_or_null("/root/LevelManager")
	if lm != null:
		lm.request_recalc()


func _try_start_drag(world_pos: Vector2) -> void:
	if world_pos.distance_to(global_position) <= click_radius:
		_dragging = true
		_drag_offset = global_position - world_pos
		get_viewport().set_input_as_handled()
		_update_aim_and_emit(world_pos)


func _try_end_drag() -> void:
	if _dragging:
		_dragging = false
		get_viewport().set_input_as_handled()


func _update_drag(world_pos: Vector2) -> void:
	var desired_pos := _clamp_to_drag_zone(world_pos + _drag_offset)
	if follow_strength >= 1.0:
		global_position = desired_pos
	else:
		global_position = global_position.lerp(desired_pos, clampf(follow_strength, 0.01, 1.0))
	get_viewport().set_input_as_handled()
	_update_aim_and_emit(world_pos)


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_pos


func _clamp_to_drag_zone(target: Vector2) -> Vector2:
	var zones := get_tree().get_nodes_in_group("drag_zone")
	if zones.is_empty():
		return target
	var zone := zones[0]
	if zone != null and zone.has_method("clamp_point"):
		return zone.call("clamp_point", target) as Vector2
	return target
