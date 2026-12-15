class_name Ball
extends CharacterBody2D
## Arcade Pong ball using substepped CharacterBody2D physics.
## Deterministic rebound angles, speed ramp with cap, and anti-stuck/anti-tunneling guards.

signal wall_bounced
signal paddle_bounced(paddle_side: int)

const BOSS_SPEED_CEILING_MULTIPLIER: float = 2.25
const MAX_TRAIL_POINTS: int = 6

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
var _boss_ball_speed_multiplier: float = 1.0
var _boss_ball_modifier_id: String = ""
var _boss_ball_activation_id: int = 0
var _boss_ball_modifier_color: Color = Color(1.0, 0.88, 0.16, 1.0)
var _boss_ball_trail_enabled: bool = false
var _environment_speed_multiplier: float = 1.0
var _environment_modifier_id: String = ""
var _environment_modifier_color: Color = Color(1.0, 0.88, 0.16, 1.0)
var _environment_trail_enabled: bool = false
var _is_grounded_return: bool = false
var _reduced_effects: bool = false
var _previous_position: Vector2 = Vector2.ZERO
var _has_previous_position: bool = false
var _trail_points: Array[Vector2] = []
var _energy_ball_enabled: bool = false
var _energy_hit_bonus: float = 0.0
var _energy_color: Color = Color(0.85098, 0.27451, 0.937255, 1)
var _base_visual_color: Color = Color(0.980392, 0.8, 0.0823529, 1)
var _rally_accel_enabled: bool = false
var _rally_accel_start_delay: float = 0.65
var _rally_accel_rate: float = 0.045
var _rally_accel_max_multiplier: float = 1.45
var _rally_accel_max_speed_cap: float = 390.0
var _rally_accel_elapsed: float = 0.0
var _rally_accel_multiplier: float = 1.0
var _rally_accel_color: Color = Color(1.0, 0.88, 0.16, 1.0)
var _rally_accel_secondary_color: Color = Color(0.18, 0.92, 1.0, 1.0)


func configure(arena: Arena) -> void:
	_arena = arena
	reset_to_center()


func configure_rally_acceleration(cfg: Dictionary) -> void:
	_rally_accel_enabled = bool(cfg.get("enabled", false))
	_rally_accel_start_delay = clampf(float(cfg.get("start_delay_seconds", 0.65)), 0.0, 5.0)
	_rally_accel_rate = clampf(float(cfg.get("accel_per_second", 0.045 if _rally_accel_enabled else 0.0)), 0.0, 0.25)
	_rally_accel_max_multiplier = clampf(float(cfg.get("max_multiplier", 1.45 if _rally_accel_enabled else 1.0)), 1.0, 1.85)
	_rally_accel_max_speed_cap = clampf(float(cfg.get("max_speed_cap", 390.0)), 180.0, 480.0)
	var p_col: Variant = cfg.get("primary_color", Color(1.0, 0.88, 0.16, 1.0))
	_rally_accel_color = p_col as Color if p_col is Color else Color(1.0, 0.88, 0.16, 1.0)
	var s_col: Variant = cfg.get("secondary_color", Color(0.18, 0.92, 1.0, 1.0))
	_rally_accel_secondary_color = s_col as Color if s_col is Color else Color(0.18, 0.92, 1.0, 1.0)
	reset_rally_acceleration_state()


func reset_rally_acceleration_state() -> void:
	_rally_accel_elapsed = 0.0
	_rally_accel_multiplier = 1.0
	if not (_boss_ball_trail_enabled and _boss_ball_speed_multiplier > 1.01):
		_trail_points.clear()
	_sync_ball_visual()
	if _active:
		velocity = _direction * get_effective_speed()
	queue_redraw()


func reset_to_center() -> void:
	_active = false
	_current_speed = starting_speed
	_direction = Vector2.RIGHT
	velocity = Vector2.ZERO
	if _arena != null:
		global_position = _arena.get_center()
	_previous_position = global_position
	_has_previous_position = false
	_trail_points.clear()
	reset_boss_ball_modifier()
	reset_environment_modifier()
	reset_rally_acceleration_state()


func set_active(enabled: bool) -> void:
	_active = enabled
	if not enabled:
		velocity = Vector2.ZERO
		_trail_points.clear()
		_has_previous_position = false
	else:
		_previous_position = global_position
		velocity = _direction * get_effective_speed()
	queue_redraw()


func is_active() -> bool:
	return _active


func get_base_speed() -> float:
	return _current_speed


func is_rally_acceleration_enabled() -> bool:
	return _rally_accel_enabled


func get_rally_acceleration_elapsed() -> float:
	return _rally_accel_elapsed


func get_rally_acceleration_multiplier() -> float:
	return _rally_accel_multiplier


func get_rally_acceleration_speed_cap() -> float:
	return _rally_accel_max_speed_cap


func get_rally_acceleration_intensity() -> float:
	if not _rally_accel_enabled or _rally_accel_max_multiplier <= 1.001:
		return 0.0
	return clampf((_rally_accel_multiplier - 1.0) / (_rally_accel_max_multiplier - 1.0), 0.0, 1.0)


func _get_ramped_base_speed() -> float:
	if not _rally_accel_enabled:
		return _current_speed
	var cap := maxf(_rally_accel_max_speed_cap, starting_speed)
	return minf(_current_speed * _rally_accel_multiplier, cap)


func get_effective_speed_ceiling() -> float:
	var raw_cap := max_speed * maxf(_speed_multiplier, 1.0) * maxf(_boss_ball_speed_multiplier, 1.0) * maxf(_environment_speed_multiplier, 1.0)
	return minf(raw_cap, max_speed * BOSS_SPEED_CEILING_MULTIPLIER)


func get_effective_speed() -> float:
	var unclipped := _get_ramped_base_speed() * _speed_multiplier * _boss_zone_speed_multiplier * _boss_ball_speed_multiplier * _environment_speed_multiplier
	return minf(unclipped, get_effective_speed_ceiling())


func is_boss_ball_speed_ceiling_reached() -> bool:
	if _boss_ball_speed_multiplier <= 1.01:
		return false
	var unclipped := _get_ramped_base_speed() * _speed_multiplier * _boss_zone_speed_multiplier * _boss_ball_speed_multiplier * _environment_speed_multiplier
	return unclipped > get_effective_speed_ceiling() + 0.01


func get_current_speed() -> float:
	return get_effective_speed()


func get_speed_multiplier() -> float:
	return _speed_multiplier


func get_boss_zone_speed_multiplier() -> float:
	return _boss_zone_speed_multiplier


func get_boss_ball_speed_multiplier() -> float:
	return _boss_ball_speed_multiplier


func get_boss_ball_modifier_id() -> String:
	return _boss_ball_modifier_id


func get_boss_ball_activation_id() -> int:
	return _boss_ball_activation_id


func get_environment_speed_multiplier() -> float:
	return _environment_speed_multiplier


func get_environment_modifier_id() -> String:
	return _environment_modifier_id


func is_grounded_return() -> bool:
	return _is_grounded_return


func is_energy_ball_enabled() -> bool:
	return _energy_ball_enabled


func set_reduced_effects(enabled: bool) -> void:
	_reduced_effects = enabled
	if enabled:
		_trail_points.clear()
	queue_redraw()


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


func set_boss_ball_modifier(
	mult: float,
	modifier_id: String = "",
	col: Color = Color(1.0, 0.88, 0.16, 1.0),
	trail_enabled: bool = false,
	activation_id: int = 0
) -> void:
	if activation_id > 0 and activation_id == _boss_ball_activation_id and modifier_id == _boss_ball_modifier_id:
		return
	var clamped := clampf(mult, 0.35, 2.5)
	_boss_ball_speed_multiplier = clamped
	_boss_ball_modifier_id = modifier_id
	_boss_ball_activation_id = activation_id
	_boss_ball_modifier_color = col
	_boss_ball_trail_enabled = trail_enabled
	if not trail_enabled:
		_trail_points.clear()
	elif _trail_points.is_empty():
		_trail_points.append(global_position)
	_sync_ball_visual()
	if _active:
		velocity = _direction * get_effective_speed()
	queue_redraw()


func set_grounded_return(enabled: bool) -> void:
	if _is_grounded_return == enabled:
		return
	_is_grounded_return = enabled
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


func reset_boss_ball_modifier() -> void:
	var changed := (
		not is_equal_approx(_boss_ball_speed_multiplier, 1.0)
		or not _boss_ball_modifier_id.is_empty()
		or _boss_ball_activation_id != 0
		or _boss_ball_trail_enabled
		or _is_grounded_return
	)
	_boss_ball_speed_multiplier = 1.0
	_boss_ball_modifier_id = ""
	_boss_ball_activation_id = 0
	_boss_ball_trail_enabled = false
	_is_grounded_return = false
	_trail_points.clear()
	if not changed:
		return
	_sync_ball_visual()
	if _active:
		velocity = _direction * get_effective_speed()
	queue_redraw()


func reset_boss_modifiers() -> void:
	var zone_changed := not is_equal_approx(_boss_zone_speed_multiplier, 1.0)
	_boss_zone_speed_multiplier = 1.0
	reset_boss_ball_modifier()
	if zone_changed:
		if _active:
			velocity = _direction * get_effective_speed()
		queue_redraw()


func set_environment_speed_multiplier(
	mult: float,
	modifier_id: String = "",
	col: Color = Color(1.0, 0.88, 0.16, 1.0),
	trail_enabled: bool = false
) -> void:
	var clamped := clampf(mult, 0.45, 2.0)
	var changed := (
		not is_equal_approx(_environment_speed_multiplier, clamped)
		or _environment_modifier_id != modifier_id
		or _environment_modifier_color != col
		or _environment_trail_enabled != trail_enabled
	)
	_environment_speed_multiplier = clamped
	_environment_modifier_id = modifier_id
	_environment_modifier_color = col
	_environment_trail_enabled = trail_enabled
	if trail_enabled and not _reduced_effects and _trail_points.is_empty():
		_trail_points.append(global_position)
	elif not trail_enabled and not (_boss_ball_trail_enabled and _boss_ball_speed_multiplier > 1.01) and not (_rally_accel_enabled and get_rally_acceleration_intensity() > 0.05):
		_trail_points.clear()
	if changed:
		_sync_ball_visual()
		if _active:
			velocity = _direction * get_effective_speed()
		queue_redraw()


func reset_environment_modifier() -> void:
	var changed := (
		not is_equal_approx(_environment_speed_multiplier, 1.0)
		or not _environment_modifier_id.is_empty()
		or _environment_trail_enabled
	)
	_environment_speed_multiplier = 1.0
	_environment_modifier_id = ""
	_environment_trail_enabled = false
	if not (_boss_ball_trail_enabled and _boss_ball_speed_multiplier > 1.01) and not (_rally_accel_enabled and get_rally_acceleration_intensity() > 0.05):
		_trail_points.clear()
	if not changed:
		return
	_sync_ball_visual()
	if _active:
		velocity = _direction * get_effective_speed()
	queue_redraw()


func _sync_ball_visual() -> void:
	var visual := get_node_or_null("Visual") as ColorRect
	if visual != null:
		if _energy_ball_enabled:
			visual.color = _energy_color
		elif not _boss_ball_modifier_id.is_empty() and _boss_ball_speed_multiplier > 1.01:
			visual.color = _boss_ball_modifier_color
		elif _environment_speed_multiplier > 1.01:
			visual.color = _base_visual_color.lerp(_environment_modifier_color, 0.65)
		elif _rally_accel_enabled and _rally_accel_multiplier > 1.01:
			var intensity := get_rally_acceleration_intensity()
			visual.color = _base_visual_color.lerp(_rally_accel_color, 0.25 + 0.55 * intensity)
		else:
			visual.color = _base_visual_color


func _draw() -> void:
	if _boss_ball_trail_enabled and _boss_ball_speed_multiplier > 1.01:
		if not _reduced_effects and _trail_points.size() >= 2:
			for i in range(_trail_points.size() - 1):
				var t0 := float(i + 1) / float(_trail_points.size())
				var p0 := to_local(_trail_points[i])
				var p1 := to_local(_trail_points[i + 1])
				draw_line(p0, p1, Color(_boss_ball_modifier_color.r, _boss_ball_modifier_color.g, _boss_ball_modifier_color.b, 0.55 * t0), 5.0 * t0)
				draw_line(p0, p1, Color(0.96, 0.99, 1.0, 0.65 * t0), 2.0 * t0)
		draw_circle(Vector2.ZERO, ball_radius + 4.5, Color(_boss_ball_modifier_color.r, _boss_ball_modifier_color.g, _boss_ball_modifier_color.b, 0.28))
		draw_arc(Vector2.ZERO, ball_radius + 3.2, 0.0, TAU, 16, Color(0.96, 0.99, 1.0, 0.92), 1.6)
	elif _environment_speed_multiplier > 1.01:
		if _environment_trail_enabled and not _reduced_effects and _trail_points.size() >= 2:
			for i in range(_trail_points.size() - 1):
				var t0 := float(i + 1) / float(_trail_points.size())
				var p0 := to_local(_trail_points[i])
				var p1 := to_local(_trail_points[i + 1])
				draw_line(p0, p1, Color(_environment_modifier_color.r, _environment_modifier_color.g, _environment_modifier_color.b, 0.42 * t0), 4.0 * t0)
				draw_line(p0, p1, Color(0.18, 0.92, 1.0, 0.54 * t0), 1.8 * t0)
		var aura_alpha := 0.14 if _reduced_effects else 0.24
		draw_circle(Vector2.ZERO, ball_radius + 3.8, Color(_environment_modifier_color.r, _environment_modifier_color.g, _environment_modifier_color.b, aura_alpha))
		draw_arc(Vector2.ZERO, ball_radius + 2.8, 0.0, TAU, 16, Color(0.18, 0.92, 1.0, 0.78 if _reduced_effects else 0.92), 1.4)
	else:
		var ramp_intensity := get_rally_acceleration_intensity()
		if _rally_accel_enabled and ramp_intensity > 0.02:
			if not _reduced_effects and _trail_points.size() >= 2:
				for i in range(_trail_points.size() - 1):
					var t0 := float(i + 1) / float(_trail_points.size())
					var p0 := to_local(_trail_points[i])
					var p1 := to_local(_trail_points[i + 1])
					draw_line(p0, p1, Color(_rally_accel_color.r, _rally_accel_color.g, _rally_accel_color.b, (0.18 + 0.34 * ramp_intensity) * t0), (2.2 + 2.4 * ramp_intensity) * t0)
					draw_line(p0, p1, Color(_rally_accel_secondary_color.r, _rally_accel_secondary_color.g, _rally_accel_secondary_color.b, (0.14 + 0.36 * ramp_intensity) * t0), (1.0 + 1.1 * ramp_intensity) * t0)
			var aura_alpha := (0.10 + 0.16 * ramp_intensity) * (0.65 if _reduced_effects else 1.0)
			draw_circle(Vector2.ZERO, ball_radius + 2.2 + 2.2 * ramp_intensity, Color(_rally_accel_color.r, _rally_accel_color.g, _rally_accel_color.b, aura_alpha))
			if not _reduced_effects:
				draw_arc(Vector2.ZERO, ball_radius + 1.8 + 1.6 * ramp_intensity, 0.0, TAU, 16, Color(_rally_accel_secondary_color.r, _rally_accel_secondary_color.g, _rally_accel_secondary_color.b, 0.22 + 0.45 * ramp_intensity), 1.2)
	if _is_grounded_return:
		draw_arc(Vector2.ZERO, ball_radius + 2.4, 0.0, TAU, 12, Color(0.18, 0.92, 1.0, 0.85), 1.4)
	if _boss_zone_speed_multiplier < 0.99:
		draw_arc(Vector2.ZERO, ball_radius + 4.0, 0.0, TAU, 16, Color(0.24, 0.92, 0.45, 0.78), 1.5)
	if _energy_ball_enabled:
		draw_circle(Vector2.ZERO, ball_radius + 4.5, Color(_energy_color.r, _energy_color.g, _energy_color.b, 0.32))
		draw_arc(Vector2.ZERO, ball_radius + 3.0, 0.0, TAU, 16, Color(0.98, 0.9, 1.0, 0.9), 1.4)


func get_direction() -> Vector2:
	return _direction


func set_direction(dir: Vector2) -> void:
	if dir.length_squared() <= 0.0001:
		return
	_direction = dir.normalized()
	if _active:
		velocity = _direction * get_effective_speed()


func get_travel_angle_deg() -> float:
	return rad_to_deg(atan2(absf(_direction.y), maxf(absf(_direction.x), 0.0001)))


func has_previous_position() -> bool:
	return _has_previous_position


func get_previous_position() -> Vector2:
	return _previous_position


func launch_serve(horizontal_dir: int, angle_sign: float = 1.0) -> void:
	var dir_x := 1.0 if horizontal_dir >= 0 else -1.0
	var dir_y := 1.0 if angle_sign >= 0.0 else -1.0
	var angle_rad := deg_to_rad(serve_angle_deg) * dir_y
	_direction = Vector2(cos(angle_rad) * dir_x, sin(angle_rad)).normalized()
	_current_speed = starting_speed
	_is_grounded_return = false
	_trail_points.clear()
	reset_rally_acceleration_state()
	_previous_position = global_position
	_has_previous_position = true
	velocity = _direction * get_effective_speed()
	_active = true
	queue_redraw()


func deflect_from_shield(out_dir_x: int, shield_x: float) -> void:
	var dir_sign := 1.0 if out_dir_x >= 0 else -1.0
	_direction.x = absf(_direction.x) * dir_sign
	if absf(_direction.x) < min_horizontal_ratio:
		_direction.x = min_horizontal_ratio * dir_sign
	_direction = _direction.normalized()
	_is_grounded_return = false
	global_position.x = shield_x + dir_sign * (ball_radius + 2.0)
	if _active:
		velocity = _direction * get_effective_speed()
	queue_redraw()


func compute_paddle_bounce(paddle_center_y: float, paddle_half_height: float, paddle_side: int) -> Vector2:
	var denom := maxf(paddle_half_height + ball_radius, 1.0)
	var offset := clampf((global_position.y - paddle_center_y) / denom, -1.0, 1.0)
	var bounce_rad := offset * deg_to_rad(max_bounce_angle_deg)
	var out_x := -1.0 if paddle_side > 0 else 1.0
	return Vector2(cos(bounce_rad) * out_x, sin(bounce_rad)).normalized()


func _physics_process(delta: float) -> void:
	if not _active:
		return

	_previous_position = global_position
	_has_previous_position = true

	if _rally_accel_enabled:
		_rally_accel_elapsed += maxf(delta, 0.0)
		var active_ramp_time := maxf(_rally_accel_elapsed - _rally_accel_start_delay, 0.0)
		var target_mult := clampf(1.0 + active_ramp_time * _rally_accel_rate, 1.0, _rally_accel_max_multiplier)
		if not is_equal_approx(target_mult, _rally_accel_multiplier):
			_rally_accel_multiplier = target_mult
			_sync_ball_visual()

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

	var show_electric_trail := (
		(_boss_ball_trail_enabled and _boss_ball_speed_multiplier > 1.01)
		or (_environment_trail_enabled and _environment_speed_multiplier > 1.01)
		or (_rally_accel_enabled and get_rally_acceleration_intensity() > 0.05)
	)
	if show_electric_trail and not _reduced_effects:
		_trail_points.append(global_position)
		if _trail_points.size() > MAX_TRAIL_POINTS:
			_trail_points.remove_at(0)
		queue_redraw()
	elif _rally_accel_enabled and get_rally_acceleration_intensity() > 0.02:
		queue_redraw()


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
	var min_v: float = clampf(min_wall_bounce_vertical_ratio, 0.0, 0.95)
	var min_h: float = clampf(min_horizontal_ratio, 0.0, 0.95)
	if min_v * min_v + min_h * min_h > 1.0:
		min_h = sqrt(maxf(1.0 - min_v * min_v, 0.0))

	if _direction.length_squared() <= 0.0001:
		var fallback_y: float = 1.0 if normal.y >= 0.0 else -1.0
		_direction = Vector2(1.0, fallback_y).normalized()
	else:
		_direction = _direction.normalized()

	var sign_y: float = 1.0 if normal.y >= 0.0 else -1.0
	if absf(normal.y) < 0.01:
		sign_y = 1.0 if _direction.y >= 0.0 else -1.0
	var sign_x: float = 1.0 if _direction.x >= 0.0 else -1.0

	if absf(_direction.y) < min_v or (absf(normal.y) >= 0.01 and _direction.y * sign_y <= 0.0):
		var target_x: float = sqrt(maxf(1.0 - min_v * min_v, 0.0))
		_direction = Vector2(sign_x * target_x, sign_y * min_v).normalized()

	if absf(_direction.x) < min_h:
		var target_y: float = sqrt(maxf(1.0 - min_h * min_h, 0.0))
		_direction = Vector2(sign_x * min_h, sign_y * target_y).normalized()


func _enforce_vertical_arena_bounds() -> void:
	if _arena == null:
		return
	var min_y: float = _arena.get_top_y() + ball_radius
	var max_y: float = _arena.get_bottom_y() - ball_radius
	if global_position.y < min_y:
		global_position.y = min_y
		if _direction.y < 0.0:
			_direction.y = absf(_direction.y)
		_sanitize_wall_direction(Vector2.DOWN)
		if _active:
			velocity = _direction * get_effective_speed()
	elif global_position.y > max_y:
		global_position.y = max_y
		if _direction.y > 0.0:
			_direction.y = -absf(_direction.y)
		_sanitize_wall_direction(Vector2.UP)
		if _active:
			velocity = _direction * get_effective_speed()
