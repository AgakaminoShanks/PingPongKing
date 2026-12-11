class_name TouchInputProvider
extends InputProvider
## Primary touchscreen input provider supporting single-active-finger tracking.
## Also works with mouse input on desktop when emulate_touch_from_mouse is enabled.

var _active_index: int = -1
var _is_pressed: bool = false
var _last_position: Vector2 = Vector2.ZERO
var _last_normalized: Vector2 = Vector2.ZERO


func get_provider_name() -> String:
	return "TouchInput"


func process_input_event(event: InputEvent, viewport_size: Vector2) -> void:
	if event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed:
			if _active_index == -1:
				_active_index = touch_event.index
				_is_pressed = true
				_last_position = touch_event.position
				_last_normalized = normalize_position(_last_position, viewport_size)
				pointer_pressed.emit(_last_position, _last_normalized)
		elif touch_event.index == _active_index:
			_last_position = touch_event.position
			_last_normalized = normalize_position(_last_position, viewport_size)
			_is_pressed = false
			_active_index = -1
			pointer_released.emit(_last_position, _last_normalized)
	elif event is InputEventScreenDrag:
		var drag_event := event as InputEventScreenDrag
		if _is_pressed and drag_event.index == _active_index:
			var delta := drag_event.position - _last_position
			_last_position = drag_event.position
			_last_normalized = normalize_position(_last_position, viewport_size)
			pointer_moved.emit(_last_position, _last_normalized, delta)


func reset() -> void:
	_active_index = -1
	_is_pressed = false
	_last_position = Vector2.ZERO
	_last_normalized = Vector2.ZERO


func is_active() -> bool:
	return _is_pressed


func get_position() -> Vector2:
	return _last_position


func get_normalized_position() -> Vector2:
	return _last_normalized
