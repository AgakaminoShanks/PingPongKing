class_name Arena
extends Node2D
## Defines the playable Pong arena bounds, scoring thresholds, and coordinate helpers.

@export var playfield_rect: Rect2 = Rect2(12.0, 100.0, 336.0, 516.0)
@export var reference_viewport_height: float = 640.0


func get_playfield_rect() -> Rect2:
	return playfield_rect


func get_top_y() -> float:
	return playfield_rect.position.y


func get_bottom_y() -> float:
	return playfield_rect.position.y + playfield_rect.size.y


func get_left_x() -> float:
	return playfield_rect.position.x


func get_right_x() -> float:
	return playfield_rect.position.x + playfield_rect.size.x


func get_center() -> Vector2:
	return playfield_rect.get_center()


func clamp_paddle_y(target_y: float, paddle_half_height: float) -> float:
	var min_y := get_top_y() + paddle_half_height
	var max_y := get_bottom_y() - paddle_half_height
	if min_y > max_y:
		return get_center().y
	return clampf(target_y, min_y, max_y)


func normalized_y_to_arena_y(normalized_y: float, paddle_half_height: float) -> float:
	var raw_y := clampf(normalized_y, 0.0, 1.0) * reference_viewport_height
	return clamp_paddle_y(raw_y, paddle_half_height)
