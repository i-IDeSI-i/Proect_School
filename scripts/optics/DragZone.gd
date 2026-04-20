# GODOT 4.2+
extends Node2D

@export var zone_size: Vector2 = Vector2(900.0, 500.0)


func _ready() -> void:
	add_to_group("drag_zone")


func clamp_point(world_point: Vector2) -> Vector2:
	var half := zone_size * 0.5
	var min_p := global_position - half
	var max_p := global_position + half
	return Vector2(
		clampf(world_point.x, min_p.x, max_p.x),
		clampf(world_point.y, min_p.y, max_p.y)
	)
