extends SceneTree
## Headless verification script for Stage 1 mobile input abstraction.
## Run with: godot --headless --script res://tests/test_input_abstraction.gd

const InputProviderScript := preload("res://scripts/core/input_provider.gd")
const TouchInputProviderScript := preload("res://scripts/core/touch_input_provider.gd")


func _init() -> void:
	var passed := _run_all_tests()
	quit(0 if passed else 1)


func _run_all_tests() -> bool:
	var provider := TouchInputProviderScript.new()
	var viewport_size := Vector2(360.0, 640.0)

	var pressed_events: Array = []
	var moved_events: Array = []
	var released_events: Array = []

	provider.pointer_pressed.connect(func(pos: Vector2, norm: Vector2) -> void:
		pressed_events.append([pos, norm])
	)
	provider.pointer_moved.connect(func(pos: Vector2, norm: Vector2, delta: Vector2) -> void:
		moved_events.append([pos, norm, delta])
	)
	provider.pointer_released.connect(func(pos: Vector2, norm: Vector2) -> void:
		released_events.append([pos, norm])
	)

	# 1. Primary finger press
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.pressed = true
	press.position = Vector2(180.0, 320.0)
	provider.process_input_event(press, viewport_size)

	if not provider.is_active():
		push_error("Expected provider to be active after touch press.")
		return false
	if pressed_events.size() != 1:
		push_error("Expected 1 pointer_pressed signal.")
		return false
	if not pressed_events[0][1].is_equal_approx(Vector2(0.5, 0.5)):
		push_error("Expected normalized center (0.5, 0.5).")
		return false

	# 2. Secondary finger press should be ignored while primary finger is active
	var secondary_press := InputEventScreenTouch.new()
	secondary_press.index = 1
	secondary_press.pressed = true
	secondary_press.position = Vector2(10.0, 10.0)
	provider.process_input_event(secondary_press, viewport_size)
	if pressed_events.size() != 1:
		push_error("Secondary touch should not hijack active primary touch.")
		return false

	# 3. Primary finger drag
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(270.0, 320.0)
	provider.process_input_event(drag, viewport_size)
	if moved_events.size() != 1:
		push_error("Expected 1 pointer_moved signal.")
		return false
	if not moved_events[0][2].is_equal_approx(Vector2(90.0, 0.0)):
		push_error("Expected drag delta (90, 0).")
		return false

	# 4. Primary finger release
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.pressed = false
	release.position = Vector2(270.0, 320.0)
	provider.process_input_event(release, viewport_size)
	if provider.is_active():
		push_error("Expected provider to be inactive after release.")
		return false
	if released_events.size() != 1:
		push_error("Expected 1 pointer_released signal.")
		return false

	# 5. Normalization guard against zero viewport
	var zero_norm: Vector2 = InputProviderScript.normalize_position(Vector2(100.0, 100.0), Vector2.ZERO)
	if zero_norm != Vector2.ZERO:
		push_error("Expected zero vector when viewport size is zero.")
		return false

	print("All Stage 1 input abstraction tests passed.")
	return true
