class_name AIPaddle
extends CharacterBody2D
## Configurable Training Bot AI opponent paddle.
## Uses smoothed perception tracking, movement speed limit, and dead zone for fair rallies.

@export var max_speed: float = 200.0
@export var reaction_dead_zone: float = 10.0
@export var reaction_smoothing: float = 9.0
@export var idle_return_factor: float = 0.45
@export var reaction_delay: float = 0.0
@export var prediction_accuracy: float = 0.0
@export var mistake_probability: float = 0.0
@export var paddle_size: Vector2 = Vector2(10.0, 68.0)
@export var paddle_side: int = 1

var _arena: Arena
var _active: bool = false
var _tracked_ball_pos: Vector2 = Vector2.ZERO
var _tracked_ball_vel: Vector2 = Vector2.ZERO
var _has_ball_sample: bool = false
var _perceived_target_y: float = 0.0
var _reaction_timer: float = 0.0
var _was_ball_approaching: bool = false
var _volley_mistake_offset: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _size_multiplier: float = 1.0
var _speed_multiplier: float = 1.0
var _boss_size_multiplier: float = 1.0
var _boss_speed_multiplier: float = 1.0
var _boss_visual_profile: Dictionary = {}
var _boss_visual_state: String = "idle"
var _boss_visual_progress: float = 0.0
var _boss_anim_time: float = 0.0
var _reduced_effects: bool = false


func _ready() -> void:
	_rng.randomize()
	_sync_paddle_scale()


func configure(arena: Arena, start_position: Vector2) -> void:
	_arena = arena
	global_position = start_position
	_perceived_target_y = start_position.y
	_has_ball_sample = false
	_reaction_timer = 0.0
	_was_ball_approaching = false
	_volley_mistake_offset = 0.0
	clamp_to_arena()


func set_active(enabled: bool) -> void:
	_active = enabled


func reset_to_center() -> void:
	if _arena != null:
		global_position.y = _arena.get_center().y
	_perceived_target_y = global_position.y
	_has_ball_sample = false
	_reaction_timer = 0.0
	_was_ball_approaching = false
	_volley_mistake_offset = 0.0


func update_ball_observation(ball_position: Vector2, ball_velocity: Vector2) -> void:
	_tracked_ball_pos = ball_position
	_tracked_ball_vel = ball_velocity
	_has_ball_sample = true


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


func set_boss_visual_profile(profile: Dictionary) -> void:
	_boss_visual_profile = profile.duplicate(true)
	_boss_visual_state = "idle"
	_boss_visual_progress = 0.0
	queue_redraw()


func set_boss_visual_state(state_name: String, progress: float = 0.0) -> void:
	_boss_visual_state = state_name
	_boss_visual_progress = clampf(progress, 0.0, 1.0)
	queue_redraw()


func set_reduced_effects(enabled: bool) -> void:
	_reduced_effects = enabled
	queue_redraw()


func get_boss_visual_state() -> String:
	return _boss_visual_state


func has_boss_visual_profile() -> bool:
	return not _boss_visual_profile.is_empty() and not str(_boss_visual_profile.get("style", "")).is_empty()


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


func _physics_process(delta: float) -> void:
	if has_boss_visual_profile() and not _reduced_effects and delta > 0.0:
		_boss_anim_time += delta
		queue_redraw()
	step_ai(delta)


func step_ai(delta: float) -> void:
	if not _active or _arena == null or delta <= 0.0:
		return

	var effective_max_speed := max_speed * _speed_multiplier * _boss_speed_multiplier
	var desired_y := _arena.get_center().y
	var move_speed := effective_max_speed * idle_return_factor

	# Track the ball with smoothed reaction lag when heading toward the AI side (+X).
	if _has_ball_sample and _tracked_ball_vel.x > 0.0:
		if not _was_ball_approaching:
			_was_ball_approaching = true
			_reaction_timer = clampf(reaction_delay, 0.0, 0.35)
			var bounded_mistake := clampf(mistake_probability, 0.0, 0.35)
			if bounded_mistake > 0.0 and _rng.randf() < bounded_mistake:
				var sign_dir := 1.0 if _rng.randf() >= 0.5 else -1.0
				_volley_mistake_offset = _rng.randf_range(26.0, 44.0) * sign_dir
			else:
				_volley_mistake_offset = 0.0

		if _reaction_timer > 0.0:
			_reaction_timer = maxf(_reaction_timer - delta, 0.0)
			desired_y = _perceived_target_y
			move_speed = effective_max_speed * idle_return_factor
		else:
			var tracked_y := _tracked_ball_pos.y
			var bounded_pred := clampf(prediction_accuracy, 0.0, 1.0)
			if bounded_pred > 0.0:
				var intercept_y := _predict_intercept_y()
				tracked_y = lerpf(tracked_y, intercept_y, bounded_pred)
			desired_y = tracked_y + _volley_mistake_offset
			move_speed = effective_max_speed
	else:
		_was_ball_approaching = false
		_reaction_timer = 0.0
		_volley_mistake_offset = 0.0

	var clamped_desired_y := _arena.clamp_paddle_y(desired_y, get_half_height())
	if absf(clamped_desired_y - global_position.y) <= reaction_dead_zone:
		_perceived_target_y = clamped_desired_y
		return

	var blend := clampf(reaction_smoothing * delta, 0.0, 1.0)
	_perceived_target_y = lerpf(_perceived_target_y, clamped_desired_y, blend)
	var target_y := _arena.clamp_paddle_y(_perceived_target_y, get_half_height())

	var diff := target_y - global_position.y
	if absf(diff) <= reaction_dead_zone:
		return

	global_position.y = move_toward(global_position.y, target_y, move_speed * delta)
	clamp_to_arena()


func _predict_intercept_y() -> float:
	if _arena == null or _tracked_ball_vel.x <= 1.0:
		return _tracked_ball_pos.y
	var dist_x := maxf((global_position.x - get_half_width()) - _tracked_ball_pos.x, 0.0)
	var time_to_reach := clampf(dist_x / _tracked_ball_vel.x, 0.0, 1.5)
	var raw_y := _tracked_ball_pos.y + _tracked_ball_vel.y * time_to_reach
	var top_bound := _arena.get_top_y() + 5.0
	var bottom_bound := _arena.get_bottom_y() - 5.0
	var span := maxf(bottom_bound - top_bound, 1.0)
	var rel := raw_y - top_bound
	# Reflect off top/bottom walls up to bounded bounces using triangle wave folding.
	var period := span * 2.0
	var mod_y := fposmod(rel, period)
	if mod_y > span:
		mod_y = period - mod_y
	return top_bound + mod_y


func _draw() -> void:
	if not has_boss_visual_profile():
		return

	var style := str(_boss_visual_profile.get("style", ""))
	if style != "xeno_orb":
		return

	var primary: Color = _boss_visual_profile.get("primary_color", Color(0.24, 0.92, 0.45, 1))
	var secondary: Color = _boss_visual_profile.get("secondary_color", Color(0.66, 0.28, 0.96, 1))
	var eye_col: Color = _boss_visual_profile.get("eye_color", Color(0.75, 1.0, 0.35, 1))
	var half_h := get_half_height()
	var is_telegraph := _boss_visual_state == "telegraph"
	var is_active := _boss_visual_state == "active" or _boss_visual_state == "cast"
	var is_cooldown := _boss_visual_state == "cooldown"

	var glow_alpha := 0.24
	if is_telegraph:
		glow_alpha = 0.55 + 0.25 * (0.5 if _reduced_effects else 0.5 + 0.5 * sin(_boss_anim_time * 10.0))
	elif is_active:
		glow_alpha = 0.45
	elif is_cooldown:
		glow_alpha = 0.14

	# Layered organic aura around paddle body without altering collision shape.
	draw_rect(Rect2(-8.0, -half_h - 3.0, 16.0, half_h * 2.0 + 6.0), Color(secondary.r, secondary.g, secondary.b, glow_alpha * 0.7))

	# Tentacle-inspired bio tendrils along outer edge and tips.
	var tentacle_count := clampi(int(_boss_visual_profile.get("tentacle_count", 6)), 2, 8)
	for i in range(tentacle_count):
		var t := float(i) / float(maxi(tentacle_count - 1, 1))
		var base_y := lerpf(-half_h + 6.0, half_h - 6.0, t)
		var sway := 0.0 if _reduced_effects else sin(_boss_anim_time * 4.2 + float(i) * 1.1) * 3.2
		var reach := 9.0 + (4.0 if is_telegraph else 0.0)
		var mid := Vector2(5.0 + reach * 0.5, base_y + sway * 0.6)
		var tip := Vector2(5.0 + reach, base_y + sway)
		var tendril_col := primary if i % 2 == 0 else secondary
		draw_line(Vector2(4.0, base_y), mid, Color(tendril_col.r, tendril_col.g, tendril_col.b, 0.85), 2.0)
		draw_line(mid, tip, Color(primary.r, primary.g, primary.b, 0.65), 1.4)
		draw_circle(tip, 1.8, Color(eye_col.r, eye_col.g, eye_col.b, 0.85))

	# Glowing central XENO-ORB eye.
	var eye_r := clampf(float(_boss_visual_profile.get("eye_radius", 7.0)), 4.0, 10.0)
	if is_telegraph:
		eye_r += 1.6 * _boss_visual_progress
	draw_circle(Vector2(-2.0, 0.0), eye_r + 3.0, Color(primary.r, primary.g, primary.b, glow_alpha))
	draw_circle(Vector2(-2.0, 0.0), eye_r, Color(0.08, 0.03, 0.14, 0.95))
	draw_arc(Vector2(-2.0, 0.0), eye_r, 0.0, TAU, 16, primary if not is_cooldown else secondary, 1.8)
	var pupil_r := eye_r * (0.58 if is_telegraph or is_active else 0.42)
	draw_circle(Vector2(-3.0, 0.0), pupil_r, eye_col if not is_cooldown else Color(0.55, 0.42, 0.72, 0.8))
	if is_telegraph:
		draw_arc(Vector2(-2.0, 0.0), eye_r + 5.0, 0.0, TAU * _boss_visual_progress, 20, eye_col, 2.0)

