extends Control
func _ready() -> void:
	$TopBar/BackButton.pressed.connect(go_to_menu)
func go_to_menu() -> void:
	GameManager.go_to_menu()
