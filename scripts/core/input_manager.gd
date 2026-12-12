extends Node
## Global input manager autoload.
## Routes device events through the active InputProvider without any gameplay coupling.

signal pointer_down(screen_pos: Vector2, normalized_pos: Vector2)
signal pointer_drag(screen_pos: Vector2, normalized_pos: Vector2, delta: Vector2)
signal pointer_up(screen_pos: Vector2, normalized_pos: Vector2)
signal provider_changed(provider_name: String)

var _provider: InputProvider


func _ready() -> void:
	set_provider(TouchInputProvider.new())


func _input(event: InputEvent) -> void:
	if _provider == null:
		return
	var viewport := get_viewport()
	var viewport_size := viewport.get_visible_rect().size if viewport != null else Vector2.ZERO
	_provider.process_input_event(event, viewport_size)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if _provider != null:
			_provider.reset()


func set_provider(new_provider: InputProvider) -> void:
	if new_provider == null:
		return
	if _provider != null:
		if _provider.pointer_pressed.is_connected(_on_provider_pressed):
			_provider.pointer_pressed.disconnect(_on_provider_pressed)
		if _provider.pointer_moved.is_connected(_on_provider_moved):
			_provider.pointer_moved.disconnect(_on_provider_moved)
		if _provider.pointer_released.is_connected(_on_provider_released):
			_provider.pointer_released.disconnect(_on_provider_released)
		_provider.reset()

	_provider = new_provider
	_provider.pointer_pressed.connect(_on_provider_pressed)
	_provider.pointer_moved.connect(_on_provider_moved)
	_provider.pointer_released.connect(_on_provider_released)
	provider_changed.emit(_provider.get_provider_name())


func get_active_provider_name() -> String:
	if _provider == null:
		return "None"
	return _provider.get_provider_name()


func is_pointer_active() -> bool:
	if _provider == null:
		return false
	return _provider.is_active()


func get_pointer_position() -> Vector2:
	if _provider == null:
		return Vector2.ZERO
	return _provider.get_position()


func get_normalized_pointer_position() -> Vector2:
	if _provider == null:
		return Vector2.ZERO
	return _provider.get_normalized_position()


func _on_provider_pressed(screen_pos: Vector2, normalized_pos: Vector2) -> void:
	pointer_down.emit(screen_pos, normalized_pos)


func _on_provider_moved(screen_pos: Vector2, normalized_pos: Vector2, delta: Vector2) -> void:
	pointer_drag.emit(screen_pos, normalized_pos, delta)


func _on_provider_released(screen_pos: Vector2, normalized_pos: Vector2) -> void:
	pointer_up.emit(screen_pos, normalized_pos)
