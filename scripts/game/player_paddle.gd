class_name PlayerPaddle
extends CharacterBody2D
## Human-controlled left paddle driven by InputManager touch/drag signals.

@export var follow_speed: float = 1800.0
@export var paddle_size: Vector2 = Vector2(10.0, 68.0)
@export var paddle_side: int = -1

var _arena: Arena
var _target_y: float = 0.0
var _is_dragging: bool = false
var _input_enabled: bool = false
var _connected_to_input: bool = false
var _size_multiplier: float = 1.0
var _speed_multiplier: float = 1.0
var _boss_size_multiplier: float = 1.0
var _boss_speed_multiplier: float = 1.0


func _ready() -> void:
	_target_y = global_position.y
	_connect_input()
	_sync_paddle_scale()


func _exit_tree() -> void:
	_disconnect_input()


func configure(arena: Arena, start_position: Vector2) -> void:
	_arena = arena
	global_position = start_position
	_target_y = start_position.y
	_is_dragging = false
	clamp_to_arena()


func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled
	if not enabled:
		_is_dragging = false
		_target_y = global_position.y
	elif _arena != null and is_inside_tree():
		var input_mgr := get_node_or_null("/root/InputManager")
		if input_mgr != null and input_mgr.is_pointer_active():
			var pointer_pos: Vector2 = input_mgr.get_pointer_position()
			if pointer_pos.y >= _arena.get_top_y() - 8.0:
				_is_dragging = true
				_target_y = _arena.clamp_paddle_y(pointer_pos.y, get_half_height())


func reset_to_center() -> void:
	if _arena != null:
		global_position.y = _arena.get_center().y
	_target_y = global_position.y
	_is_dragging = false


func get_side() -> int:
	return paddle_side


func get_half_height() -> float:
	return (paddle_size.y * _size_multiplier * _boss_size_multiplier) * 0.5


func get_half_width() -> float:
	return paddle_size.x * 0.5


func get_size_multiplier() -> float:
	return _size_multiplier


func get_speed_multiplier() -> float:
	return _speed_multiplier


func set_size_multiplier(mult: float) -> void:
	_size_multiplier = clampf(mult, 0.55, 1.8)
	_sync_paddle_scale()
	clamp_to_arena()


func set_speed_multiplier(mult: float) -> void:
	_speed_multiplier = clampf(mult, 0.5, 2.0)


func set_boss_modifiers(size_mult: float = 1.0, speed_mult: float = 1.0) -> void:
	_boss_size_multiplier = clampf(size_mult, 0.55, 1.8)
	_boss_speed_multiplier = clampf(speed_mult, 0.4, 2.0)
	_sync_paddle_scale()
	clamp_to_arena()


func reset_power_up_modifiers() -> void:
	_size_multiplier = 1.0
	_speed_multiplier = 1.0
	_sync_paddle_scale()
	clamp_to_arena()


func reset_boss_modifiers() -> void:
	if is_equal_approx(_boss_size_multiplier, 1.0) and is_equal_approx(_boss_speed_multiplier, 1.0):
		return
	_boss_size_multiplier = 1.0
	_boss_speed_multiplier = 1.0
	_sync_paddle_scale()
	clamp_to_arena()


func _sync_paddle_scale() -> void:
	var total_size := _size_multiplier * _boss_size_multiplier
	var half_h := get_half_height()
	var visual := get_node_or_null("Visual") as ColorRect
	if visual != null:
		visual.offset_top = -half_h
		visual.offset_bottom = half_h
	var col_shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col_shape != null:
		col_shape.scale = Vector2(1.0, total_size)


func clamp_to_arena() -> void:
	if _arena != null:
		global_position.y = _arena.clamp_paddle_y(global_position.y, get_half_height())
		_target_y = _arena.clamp_paddle_y(_target_y, get_half_height())


func _physics_process(delta: float) -> void:
	if not _input_enabled or _arena == null:
		return
	var clamped_target := _arena.clamp_paddle_y(_target_y, get_half_height())
	global_position.y = move_toward(global_position.y, clamped_target, (follow_speed * _speed_multiplier * _boss_speed_multiplier) * delta)
	clamp_to_arena()


func apply_pointer_down(screen_pos: Vector2, _normalized_pos: Vector2) -> void:
	if not _input_enabled or _arena == null:
		return
	# Ignore initial taps inside the top HUD bar so Pause taps do not move the paddle.
	if screen_pos.y < _arena.get_top_y() - 8.0:
		return
	_is_dragging = true
	_target_y = _arena.clamp_paddle_y(screen_pos.y, get_half_height())


func apply_pointer_drag(screen_pos: Vector2, _normalized_pos: Vector2) -> void:
	if not _input_enabled or not _is_dragging or _arena == null:
		return
	_target_y = _arena.clamp_paddle_y(screen_pos.y, get_half_height())


func apply_pointer_up() -> void:
	_is_dragging = false
	_target_y = global_position.y


func _connect_input() -> void:
	if _connected_to_input:
		return
	var input_mgr := get_node_or_null("/root/InputManager")
	if input_mgr == null:
		return
	if not input_mgr.pointer_down.is_connected(_on_pointer_down):
		input_mgr.pointer_down.connect(_on_pointer_down)
	if not input_mgr.pointer_drag.is_connected(_on_pointer_drag):
		input_mgr.pointer_drag.connect(_on_pointer_drag)
	if not input_mgr.pointer_up.is_connected(_on_pointer_up):
		input_mgr.pointer_up.connect(_on_pointer_up)
	_connected_to_input = true


func _disconnect_input() -> void:
	if not _connected_to_input:
		return
	var input_mgr := get_node_or_null("/root/InputManager")
	if input_mgr != null:
		if input_mgr.pointer_down.is_connected(_on_pointer_down):
			input_mgr.pointer_down.disconnect(_on_pointer_down)
		if input_mgr.pointer_drag.is_connected(_on_pointer_drag):
			input_mgr.pointer_drag.disconnect(_on_pointer_drag)
		if input_mgr.pointer_up.is_connected(_on_pointer_up):
			input_mgr.pointer_up.disconnect(_on_pointer_up)
	_connected_to_input = false


func _on_pointer_down(screen_pos: Vector2, normalized_pos: Vector2) -> void:
	apply_pointer_down(screen_pos, normalized_pos)


func _on_pointer_drag(screen_pos: Vector2, normalized_pos: Vector2, _delta: Vector2) -> void:
	apply_pointer_drag(screen_pos, normalized_pos)


func _on_pointer_up(_screen_pos: Vector2, _normalized_pos: Vector2) -> void:
	apply_pointer_up()
