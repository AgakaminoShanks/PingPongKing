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
	return (paddle_size.y * _size_multiplier) * 0.5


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


func reset_power_up_modifiers() -> void:
	_size_multiplier = 1.0
	_speed_multiplier = 1.0
	_sync_paddle_scale()
	clamp_to_arena()


func _sync_paddle_scale() -> void:
	var half_h := get_half_height()
	var visual := get_node_or_null("Visual") as ColorRect
	if visual != null:
		visual.offset_top = -half_h
		visual.offset_bottom = half_h
	var col_shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col_shape != null:
		col_shape.scale = Vector2(1.0, _size_multiplier)


func clamp_to_arena() -> void:
	if _arena != null:
		global_position.y = _arena.clamp_paddle_y(global_position.y, get_half_height())


func _physics_process(delta: float) -> void:
	step_ai(delta)


func step_ai(delta: float) -> void:
	if not _active or _arena == null or delta <= 0.0:
		return

	var effective_max_speed := max_speed * _speed_multiplier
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

