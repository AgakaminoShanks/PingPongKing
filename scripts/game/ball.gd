class_name Ball
extends CharacterBody2D
## Arcade Pong ball using substepped CharacterBody2D physics.
## Deterministic rebound angles, speed ramp with cap, and anti-stuck/anti-tunneling guards.

signal wall_bounced
signal paddle_bounced(paddle_side: int)

@export var starting_speed: float = 220.0
@export var speed_increment: float = 14.0
@export var max_speed: float = 420.0
@export var max_bounce_angle_deg: float = 52.0
@export var min_wall_bounce_vertical_ratio: float = 0.14
@export var min_horizontal_ratio: float = 0.35
@export var ball_radius: float = 5.0
@export var serve_angle_deg: float = 14.0

var _arena: Arena
var _active: bool = false
var _direction: Vector2 = Vector2.RIGHT
var _current_speed: float = 0.0


func configure(arena: Arena) -> void:
	_arena = arena
	reset_to_center()


func reset_to_center() -> void:
	_active = false
	_current_speed = starting_speed
	_direction = Vector2.RIGHT
	velocity = Vector2.ZERO
	if _arena != null:
		global_position = _arena.get_center()


func set_active(enabled: bool) -> void:
	_active = enabled
	if not enabled:
		velocity = Vector2.ZERO
	else:
		velocity = _direction * _current_speed


func is_active() -> bool:
	return _active


func get_current_speed() -> float:
	return _current_speed


func get_direction() -> Vector2:
	return _direction


func launch_serve(horizontal_dir: int, angle_sign: float = 1.0) -> void:
	var dir_x := 1.0 if horizontal_dir >= 0 else -1.0
	var dir_y := 1.0 if angle_sign >= 0.0 else -1.0
	var angle_rad := deg_to_rad(serve_angle_deg) * dir_y
	_direction = Vector2(cos(angle_rad) * dir_x, sin(angle_rad)).normalized()
	_current_speed = starting_speed
	velocity = _direction * _current_speed
	_active = true


func compute_paddle_bounce(paddle_center_y: float, paddle_half_height: float, paddle_side: int) -> Vector2:
	var denom := maxf(paddle_half_height + ball_radius, 1.0)
	var offset := clampf((global_position.y - paddle_center_y) / denom, -1.0, 1.0)
	var bounce_rad := offset * deg_to_rad(max_bounce_angle_deg)
	var out_x := -1.0 if paddle_side > 0 else 1.0
	return Vector2(cos(bounce_rad) * out_x, sin(bounce_rad)).normalized()


func _physics_process(delta: float) -> void:
	if not _active:
		return

	var travel_distance := _current_speed * delta
	var max_step := maxf(ball_radius * 0.9, 1.0)
	var substeps := clampi(int(ceilf(travel_distance / max_step)), 1, 8)
	var step_delta := delta / float(substeps)

	for _i in range(substeps):
		var collision := move_and_collide(_direction * _current_speed * step_delta)
		if collision != null:
			_handle_collision(collision)

	_enforce_vertical_arena_bounds()
	velocity = _direction * _current_speed


func _handle_collision(collision: KinematicCollision2D) -> void:
	var collider := collision.get_collider()
	if collider != null and collider.has_method("get_side") and collider.has_method("get_half_height"):
		var side: int = collider.get_side()
		var half_h: float = collider.get_half_height()
		var half_w: float = collider.get_half_width() if collider.has_method("get_half_width") else 5.0
		var out_x := -1.0 if side > 0 else 1.0
		var approaching_paddle: bool = (side < 0 and _direction.x < 0.0) or (side > 0 and _direction.x > 0.0)

		# Avoid pulling the ball back if it is already behind the paddle's outer edge.
		var in_front_of_back_edge: bool = (
			(side < 0 and global_position.x >= collider.global_position.x - half_w)
			or (side > 0 and global_position.x <= collider.global_position.x + half_w)
		)
		if approaching_paddle and in_front_of_back_edge:
			_direction = compute_paddle_bounce(collider.global_position.y, half_h, side)
			_current_speed = minf(_current_speed + speed_increment, max_speed)
			var safe_x: float = collider.global_position.x + out_x * (half_w + ball_radius + 1.0)
			if (out_x > 0.0 and global_position.x < safe_x) or (out_x < 0.0 and global_position.x > safe_x):
				global_position.x = safe_x
			_enforce_vertical_arena_bounds()
			paddle_bounced.emit(side)
			return
		if not approaching_paddle:
			# Ball already moving away from this paddle; nudge clear without re-accelerating.
			var clear_x: float = collider.global_position.x + out_x * (half_w + ball_radius + 1.0)
			if (out_x > 0.0 and global_position.x < clear_x) or (out_x < 0.0 and global_position.x > clear_x):
				global_position.x = clear_x
			return

	var normal := collision.get_normal()
	_direction = _direction.bounce(normal).normalized()
	_sanitize_wall_direction(normal)
	wall_bounced.emit()


func _sanitize_wall_direction(normal: Vector2) -> void:
	if absf(_direction.y) < min_wall_bounce_vertical_ratio:
		var sign_y := 1.0 if normal.y >= 0.0 else -1.0
		_direction.y = min_wall_bounce_vertical_ratio * sign_y
		_direction = _direction.normalized()
	if absf(_direction.x) < min_horizontal_ratio:
		var sign_x := 1.0 if _direction.x >= 0.0 else -1.0
		_direction.x = min_horizontal_ratio * sign_x
		_direction = _direction.normalized()


func _enforce_vertical_arena_bounds() -> void:
	if _arena == null:
		return
	var min_y := _arena.get_top_y() + ball_radius
	var max_y := _arena.get_bottom_y() - ball_radius
	if global_position.y < min_y:
		global_position.y = min_y
		if _direction.y < 0.0:
			_direction.y = absf(_direction.y)
			_sanitize_wall_direction(Vector2.DOWN)
	elif global_position.y > max_y:
		global_position.y = max_y
		if _direction.y > 0.0:
			_direction.y = -absf(_direction.y)
			_sanitize_wall_direction(Vector2.UP)
