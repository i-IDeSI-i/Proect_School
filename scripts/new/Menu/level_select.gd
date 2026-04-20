extends Control

@export var locked_texture: Texture2D
@export var opened_texture: Texture2D
@export var completed_texture: Texture2D


func _ready() -> void:
	$TopBar/BackButton.pressed.connect(go_to_menu)
	_setup_level_buttons()

func go_to_menu() -> void:
	GameManager.go_to_menu()


func _setup_level_buttons() -> void:
	# Ручной режим: создаешь TextureButton в сцене сам.
	# Для каждой кнопки выставь metadata:
	# - level_id (int)
	# - scene_path (String, опционально)
	var button_nodes := get_tree().get_nodes_in_group("level_button")
	if button_nodes.is_empty():
		button_nodes = _collect_level_buttons_fallback(self)

	for n in button_nodes:
		if not (n is TextureButton):
			continue

		var btn := n as TextureButton
		if not btn.has_meta("level_id"):
			continue

		var level_id := int(btn.get_meta("level_id"))
		var unlocked := GameManager.is_level_unlocked(level_id)
		var completed := GameManager.is_level_completed(level_id)

		btn.disabled = not unlocked
		_apply_button_texture(btn, unlocked, completed)

		if not btn.pressed.is_connected(_on_level_button_pressed.bind(btn)):
			btn.pressed.connect(_on_level_button_pressed.bind(btn))


func _apply_button_texture(btn: TextureButton, unlocked: bool, completed: bool) -> void:
	if completed and completed_texture != null:
		btn.texture_normal = completed_texture
		btn.texture_pressed = completed_texture
		btn.texture_hover = completed_texture
		return

	if unlocked:
		if opened_texture != null:
			btn.texture_normal = opened_texture
			btn.texture_pressed = opened_texture
			btn.texture_hover = opened_texture
	else:
		if locked_texture != null:
			btn.texture_normal = locked_texture
			btn.texture_pressed = locked_texture
			btn.texture_hover = locked_texture


func _on_level_button_pressed(btn: TextureButton) -> void:
	if btn == null or not btn.has_meta("level_id"):
		return
	var level_id := int(btn.get_meta("level_id"))
	if not GameManager.is_level_unlocked(level_id):
		return

	var scene_path := ""
	if btn.has_meta("scene_path"):
		scene_path = String(btn.get_meta("scene_path"))

	if scene_path.is_empty():
		GameManager.go_to_level(level_id)
	else:
		GameManager.go_to_level_scene(level_id, scene_path)


func _collect_level_buttons_fallback(root: Node) -> Array[Node]:
	var result: Array[Node] = []
	for child in root.get_children():
		if child is TextureButton and child.has_meta("level_id"):
			result.append(child)
		result.append_array(_collect_level_buttons_fallback(child))
	return result
