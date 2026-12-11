class_name InputProvider
extends RefCounted
## Base interface for pluggable input providers.
## Keeps raw input translation decoupled from gameplay and UI consumers.

@warning_ignore("unused_signal")
signal pointer_pressed(screen_pos: Vector2, normalized_pos: Vector2)

@warning_ignore("unused_signal")
signal pointer_moved(screen_pos: Vector2, normalized_pos: Vector2, delta: Vector2)

@warning_ignore("unused_signal")
signal pointer_released(screen_pos: Vector2, normalized_pos: Vector2)


func get_provider_name() -> String:
	return "BaseInputProvider"


func process_input_event(_event: InputEvent, _viewport_size: Vector2) -> void:
	pass


func reset() -> void:
	pass


func is_active() -> bool:
	return false


func get_position() -> Vector2:
	return Vector2.ZERO


func get_normalized_position() -> Vector2:
	return Vector2.ZERO


static func normalize_position(pos: Vector2, viewport_size: Vector2) -> Vector2:
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return Vector2.ZERO
	return Vector2(
		clampf(pos.x / viewport_size.x, 0.0, 1.0),
		clampf(pos.y / viewport_size.y, 0.0, 1.0)
	)
