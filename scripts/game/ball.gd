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
var _speed_multiplier: float = 1.0
var _boss_zone_speed_multiplier: float = 1.0
var _energy_ball_enabled: bool = false
var _energy_hit_bonus: float = 0.0
var _energy_color: Color = Color(0.85098, 0.27451, 0.937255, 1)
var _base_visual_color: Color = Color(0.980392, 0.8, 0.0823529, 1)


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
		velocity = _direction * get_effective_speed()


func is_active() -> bool:
	return _active


func get_base_speed() -> float:
	return _current_speed


func get_effective_speed() -> float:
	var cap := max_speed * maxf(_speed_multiplier, 1.0)
	return minf(_current_speed * _speed_multiplier * _boss_zone_speed_multiplier, cap)


func get_current_speed() -> float:
	return get_effective_speed()


func get_speed_multiplier() -> float:
	return _speed_multiplier


func get_boss_zone_speed_multiplier() -> float:
	return _boss_zone_speed_multiplier


func is_energy_ball_enabled() -> bool:
	return _energy_ball_enabled


func set_base_visual_color(col: Color) -> void:
	_base_visual_color = col
	_sync_ball_visual()


func set_speed_multiplier(mult: float) -> void:
	_speed_multiplier = clampf(mult, 0.65, 1.45)
	if _active:
		velocity = _direction * get_effective_speed()


func set_boss_zone_speed_multiplier(mult: float) -> void:
	var clamped := clampf(mult, 0.45, 1.65)
	if is_equal_approx(_boss_zone_speed_multiplier, clamped):
		return
	_boss_zone_speed_multiplier = clamped
	if _active:
		velocity = _direction * get_effective_speed()
	queue_redraw()


func set_energy_ball_state(enabled: bool, hit_bonus: float = 0.0, energy_col: Color = Color(0.85098, 0.27451, 0.937255, 1)) -> void:
	_energy_ball_enabled = enabled
	_energy_hit_bonus = maxf(hit_bonus, 0.0) if enabled else 0.0
	_energy_color = energy_col
	_sync_ball_visual()
	queue_redraw()


func reset_power_up_modifiers() -> void:
	_speed_multiplier = 1.0
	_energy_ball_enabled = false
	_energy_hit_bonus = 0.0
	_sync_ball_visual()
	if _active:
		velocity = _direction * get_effective_speed()
	queue_redraw()


func reset_boss_modifiers() -> void:
	if is_equal_approx(_boss_zone_speed_multiplier, 1.0):
		return
	_boss_zone_speed_multiplier = 1.0
	if _active:
		velocity = _direction * get_effective_speed()
	queue_redraw()


func _sync_ball_visual() -> void:
	var visual := get_node_or_null("Visual") as ColorRect
	if visual != null:
		visual.color = _energy_color if _energy_ball_enabled else _base_visual_color


func _draw() -> void:
	if _boss_zone_speed_multiplier < 0.99:
		draw_arc(Vector2.ZERO, ball_radius + 4.0, 0.0, TAU, 16, Color(0.24, 0.92, 0.45, 0.78), 1.5)
	if _energy_ball_enabled:
		draw_circle(Vector2.ZERO, ball_radius + 4.5, Color(_energy_color.r, _energy_color.g, _energy_color.b, 0.32))
		draw_arc(Vector2.ZERO, ball_radius + 3.0, 0.0, TAU, 16, Color(0.98, 0.9, 1.0, 0.9), 1.4)


func get_direction() -> Vector2:
	return _direction


func launch_serve(horizontal_dir: int, angle_sign: float = 1.0) -> void:
	var dir_x := 1.0 if horizontal_dir >= 0 else -1.0
	var dir_y := 1.0 if angle_sign >= 0.0 else -1.0
	var angle_rad := deg_to_rad(serve_angle_deg) * dir_y
	_direction = Vector2(cos(angle_rad) * dir_x, sin(angle_rad)).normalized()
	_current_speed = starting_speed
	velocity = _direction * get_effective_speed()
	_active = true


func deflect_from_shield(out_dir_x: int, shield_x: float) -> void:
	var dir_sign := 1.0 if out_dir_x >= 0 else -1.0
	_direction.x = absf(_direction.x) * dir_sign
	if absf(_direction.x) < min_horizontal_ratio:
		_direction.x = min_horizontal_ratio * dir_sign
	_direction = _direction.normalized()
	global_position.x = shield_x + dir_sign * (ball_radius + 2.0)
	if _active:
		velocity = _direction * get_effective_speed()


func compute_paddle_bounce(paddle_center_y: float, paddle_half_height: float, paddle_side: int) -> Vector2:
	var denom := maxf(paddle_half_height + ball_radius, 1.0)
	var offset := clampf((global_position.y - paddle_center_y) / denom, -1.0, 1.0)
	var bounce_rad := offset * deg_to_rad(max_bounce_angle_deg)
	var out_x := -1.0 if paddle_side > 0 else 1.0
	return Vector2(cos(bounce_rad) * out_x, sin(bounce_rad)).normalized()


func _physics_process(delta: float) -> void:
	if not _active:
		return

	var eff_speed := get_effective_speed()
	var travel_distance := eff_speed * delta
	var max_step := maxf(ball_radius * 0.9, 1.0)
	var substeps := clampi(int(ceilf(travel_distance / max_step)), 1, 12)
	var step_delta := delta / float(substeps)

	for _i in range(substeps):
		eff_speed = get_effective_speed()
		var collision := move_and_collide(_direction * eff_speed * step_delta)
		if collision != null:
			_handle_collision(collision)

	_enforce_vertical_arena_bounds()
	velocity = _direction * get_effective_speed()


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
			var inc := speed_increment + (_energy_hit_bonus if _energy_ball_enabled else 0.0)
			_current_speed = minf(_current_speed + inc, max_speed)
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
