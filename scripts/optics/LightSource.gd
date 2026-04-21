# GODOT 4.2+
extends Node2D

signal ray_updated(points: PackedVector2Array)

@export var max_bounces: int = 10
@export var max_distance: float = 2400.0
@export var start_direction: Vector2 = Vector2.RIGHT
@export var use_node_rotation_for_direction: bool = true
@export var click_radius: float = 48.0

@export var ray_width: float = 4.0
@export var ray_color: Color = Color(2.55, 2.50, 2.21, 0.5)

@export var hit_eps: float = 1.0 # небольшое смещение от поверхности, чтобы не ловить самоколлизии

var _active: bool = false
var _line_pool: Array[Line2D] = []
var _last_touch_press_ms: int = -100000
var _mouse_after_touch_block_ms: int = 180


func _ready() -> void:
	start_direction = start_direction.normalized()
	var lm := get_node_or_null("/root/LevelManager")
	if lm != null and not lm.optics_changed.is_connected(_on_optics_changed):
		lm.optics_changed.connect(_on_optics_changed)

	_rebuild_lines([])


func _exit_tree() -> void:
	var lm := get_node_or_null("/root/LevelManager")
	if lm != null and lm.optics_changed.is_connected(_on_optics_changed):
		lm.optics_changed.disconnect(_on_optics_changed)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		# На мобильных одно касание может дублироваться как MouseButton.
		# Игнорируем "мышь" сразу после ScreenTouch, чтобы не было мгновенного on->off.
		var now_ms := Time.get_ticks_msec()
		if now_ms - _last_touch_press_ms <= _mouse_after_touch_block_ms:
			return
		var mp := _screen_to_world(event.position)
		_try_toggle_from_point(mp)
	elif event is InputEventScreenTouch and event.pressed:
		_last_touch_press_ms = Time.get_ticks_msec()
		var tp := _screen_to_world(event.position)
		_try_toggle_from_point(tp)


func _try_toggle_from_point(world_point: Vector2) -> void:
	if world_point.distance_to(global_position) <= click_radius:
		_active = not _active
		var lm := get_node_or_null("/root/LevelManager")
		if lm != null and _active:
			lm.reset_level_state()
		_recalculate_and_draw()


func _screen_to_world(screen_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_pos


func _on_optics_changed() -> void:
	if _active:
		_recalculate_and_draw()


func _recalculate_and_draw() -> void:
	var lm := get_node_or_null("/root/LevelManager")
	if not _active:
		if lm != null:
			lm.begin_recalc()
			lm.end_recalc()
		_rebuild_lines([])
		return

	if lm != null:
		lm.begin_recalc()

	var branches: Array[PackedVector2Array] = []
	var pts := PackedVector2Array([global_position])
	cast_ray(global_position, _get_initial_direction(), 0, pts, branches)

	_rebuild_lines(branches)
	if lm != null:
		lm.end_recalc()


func _rebuild_lines(branches: Array[PackedVector2Array]) -> void:
	# Пул линий — стабильно и детерминированно (без лишних нод при каждом пересчёте).
	while _line_pool.size() < branches.size():
		var l := Line2D.new()
		l.width = ray_width
		l.default_color = ray_color
		l.antialiased = true
		l.z_index = 100
		add_child(l)
		_line_pool.append(l)

	for i in range(_line_pool.size()):
		var line := _line_pool[i]
		if i < branches.size():
			line.visible = true
			var local_pts := PackedVector2Array()
			local_pts.resize(branches[i].size())
			for p_i in range(branches[i].size()):
				local_pts[p_i] = to_local(branches[i][p_i])
			line.points = local_pts
			ray_updated.emit(branches[i])
		else:
			line.visible = false
			line.clear_points()


func cast_ray(origin: Vector2, direction: Vector2, depth: int, points_so_far: PackedVector2Array, branches: Array[PackedVector2Array]) -> void:
	# Рекурсивная функция трассировки.
	if depth >= max_bounces:
		branches.append(points_so_far)
		return

	var dir := direction.normalized()
	if dir.is_zero_approx():
		branches.append(points_so_far)
		return

	var ray := RayCast2D.new()
	ray.collide_with_areas = true
	ray.collide_with_bodies = true
	ray.enabled = true
	ray.target_position = dir * max_distance

	# Чтобы RayCast работал, он должен быть в дереве.
	get_tree().current_scene.add_child(ray)
	ray.global_position = origin
	ray.force_raycast_update()

	var hit := ray.is_colliding()
	var end_point := origin + dir * max_distance
	var collider: Object = null
	var normal := Vector2.ZERO

	if hit:
		end_point = ray.get_collision_point()
		collider = ray.get_collider()
		normal = ray.get_collision_normal()

	ray.queue_free()

	var new_points := points_so_far.duplicate()
	new_points.append(end_point)

	if not hit or collider == null:
		branches.append(new_points)
		return

	if collider is Node:
		var node := _resolve_optics_node(collider as Node)

		if node.is_in_group("target"):
			node = _resolve_target_logic_node(node)
			var lm := get_node_or_null("/root/LevelManager")
			if lm != null:
				lm.mark_target_lit(node)
			if node.has_method("light_hit"):
				node.call_deferred("light_hit")
			branches.append(new_points)
			return

		if node.is_in_group("mirror"):
			var reflected := _reflect(dir, normal).normalized()
			cast_ray(end_point + reflected * hit_eps, reflected, depth + 1, new_points, branches)
			return

		if node.is_in_group("prism"):
			var split_angle := 15.0
			if node.has_method("get_split_angle_deg"):
				split_angle = float(node.call("get_split_angle_deg"))

			var d1 := dir.rotated(deg_to_rad(split_angle)).normalized()
			var d2 := dir.rotated(deg_to_rad(-split_angle)).normalized()

			cast_ray(end_point + d1 * hit_eps, d1, depth + 1, new_points.duplicate(), branches)
			cast_ray(end_point + d2 * hit_eps, d2, depth + 1, new_points.duplicate(), branches)
			return

		if node.is_in_group("distributor"):
			var out_dir := dir
			if node.has_method("get_output_direction"):
				out_dir = (node.call("get_output_direction") as Vector2).normalized()
			cast_ray(end_point + out_dir * hit_eps, out_dir, depth + 1, new_points, branches)
			return

		# Любая стена/препятствие: останавливаем ветку.
		if node.is_in_group("wall"):
			branches.append(new_points)
			return

	# Если не нашли подходящую группу — считаем это препятствием.
	branches.append(new_points)


func _reflect(incident: Vector2, normal: Vector2) -> Vector2:
	# incident отражаем относительно нормали: R = I - 2*(I·N)*N
	var n := normal.normalized()
	return incident - 2.0 * incident.dot(n) * n


func _resolve_optics_node(hit_node: Node) -> Node:
	# RayCast обычно возвращает коллайдер (StaticBody2D/Area2D).
	# Логика/скрипт может висеть на родителе Node2D, поэтому поднимаемся вверх.
	var current: Node = hit_node
	while current != null:
		if current.is_in_group("mirror") or current.is_in_group("prism") or current.is_in_group("distributor") or current.is_in_group("target") or current.is_in_group("wall"):
			return current
		if current.has_method("get_output_direction") or current.has_method("get_split_angle_deg") or current.has_method("light_hit"):
			return current
		current = current.get_parent()
	return hit_node


func _get_initial_direction() -> Vector2:
	if use_node_rotation_for_direction:
		return Vector2.RIGHT.rotated(global_rotation).normalized()
	return start_direction.normalized()


func _resolve_target_logic_node(node: Node) -> Node:
	# Попадание часто приходит в коллайдер (StaticBody2D), а логика цели висит на родителе.
	var current: Node = node
	while current != null:
		if current.has_method("light_hit"):
			return current
		current = current.get_parent()
	return node
