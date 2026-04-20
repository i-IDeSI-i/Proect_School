# GODOT 4.2+
extends Node

signal level_won()
signal optics_changed()

# Для уровней с несколькими мишенями: победа когда все освещены одновременно
# в рамках текущего пересчета лучей.
var _targets: Dictionary = {} # Node -> bool(lit_in_current_recalc)
var _won_emitted: bool = false
var _recalc_pending: bool = false


func _ready() -> void:
	# Подписываемся на будущие появления Target, чтобы не требовать прямых ссылок.
	get_tree().node_added.connect(_on_node_added)
	get_tree().node_removed.connect(_on_node_removed)

	# Регистрируем уже существующие Target в сцене (если LevelManager поднимается позже).
	for n in get_tree().get_nodes_in_group("target"):
		register_target(n)
	# После готовности всех _ready() пересобираем реестр, чтобы убрать коллайдеры-мишени.
	call_deferred("_rebuild_target_registry")


func request_recalc() -> void:
	# Эту функцию вызывают оптические элементы, когда игрок меняет угол/позицию.
	if _recalc_pending:
		return
	_recalc_pending = true
	_emit_recalc_next_physics()


func begin_recalc() -> void:
	# Сбрасываем "подсвечено в этом пересчете" перед новой трассировкой.
	for t in _targets.keys():
		_targets[t] = false
		_set_target_visual(t, false)


func end_recalc() -> void:
	_try_emit_win()


func register_target(target: Node) -> void:
	target = _resolve_target_logic_node(target)
	if target == null:
		return
	if not is_instance_valid(target):
		return
	if not target.has_method("light_hit") and not target.has_method("set_lit_state"):
		return
	if _targets.has(target):
		return

	_targets[target] = false
	_set_target_visual(target, false)

	# Подключаем сигнал без прямых ссылок в сцене: автозахват по группе.
	if target.has_signal("target_hit"):
		var callable := Callable(self, "_on_target_hit").bind(target)
		if not target.target_hit.is_connected(callable):
			target.target_hit.connect(callable)


func notify_target_hit(target: Node) -> void:
	# Совместимость со старым API.
	mark_target_lit(target)


func mark_target_lit(target: Node) -> void:
	target = _resolve_target_logic_node(target)
	if target == null or not is_instance_valid(target):
		return
	if not _targets.has(target):
		register_target(target)

	_targets[target] = true
	_set_target_visual(target, true)


func reset_level_state() -> void:
	# Можно вызывать при рестарте уровня/включении источника.
	_won_emitted = false
	begin_recalc()


func _try_emit_win() -> void:
	if _won_emitted:
		return
	if _targets.is_empty():
		return
	for hit in _targets.values():
		if hit != true:
			return
	_won_emitted = true
	level_won.emit()


func _on_target_hit(target: Node) -> void:
	mark_target_lit(target)


func _on_node_added(n: Node) -> void:
	if n != null and n.is_in_group("target"):
		register_target(n)


func _on_node_removed(n: Node) -> void:
	if n == null:
		return
	_targets.erase(n)


func _set_target_visual(target: Node, is_lit: bool) -> void:
	if target == null or not is_instance_valid(target):
		return
	if target.has_method("set_lit_state"):
		target.call("set_lit_state", is_lit)


func _resolve_target_logic_node(target: Node) -> Node:
	if target == null:
		return null
	var current: Node = target
	while current != null:
		if current.has_method("light_hit") or current.has_method("set_lit_state"):
			return current
		current = current.get_parent()
	return target


func _rebuild_target_registry() -> void:
	var rebuilt: Dictionary = {}
	for n in get_tree().get_nodes_in_group("target"):
		var logic := _resolve_target_logic_node(n)
		if logic == null or not is_instance_valid(logic):
			continue
		if not logic.has_method("light_hit") and not logic.has_method("set_lit_state"):
			continue
		rebuilt[logic] = false
		_set_target_visual(logic, false)

		if logic.has_signal("target_hit"):
			var callable := Callable(self, "_on_target_hit").bind(logic)
			if not logic.target_hit.is_connected(callable):
				logic.target_hit.connect(callable)

	_targets = rebuilt


func _emit_recalc_next_physics() -> void:
	await get_tree().physics_frame
	_recalc_pending = false
	optics_changed.emit()
