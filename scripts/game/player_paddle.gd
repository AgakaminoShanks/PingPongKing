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


func _ready() -> void:
	_target_y = global_position.y
	_connect_input()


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
	return paddle_size.y * 0.5


func get_half_width() -> float:
	return paddle_size.x * 0.5


func clamp_to_arena() -> void:
	if _arena != null:
		global_position.y = _arena.clamp_paddle_y(global_position.y, get_half_height())
		_target_y = _arena.clamp_paddle_y(_target_y, get_half_height())


func _physics_process(delta: float) -> void:
	if not _input_enabled or _arena == null:
		return
	var clamped_target := _arena.clamp_paddle_y(_target_y, get_half_height())
	global_position.y = move_toward(global_position.y, clamped_target, follow_speed * delta)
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
