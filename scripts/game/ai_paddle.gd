class_name AIPaddle
extends CharacterBody2D
## Configurable Training Bot AI opponent paddle.
## Uses smoothed perception tracking, movement speed limit, and dead zone for fair rallies.

@export var max_speed: float = 200.0
@export var reaction_dead_zone: float = 10.0
@export var reaction_smoothing: float = 9.0
@export var idle_return_factor: float = 0.45
@export var paddle_size: Vector2 = Vector2(10.0, 68.0)
@export var paddle_side: int = 1

var _arena: Arena
var _active: bool = false
var _tracked_ball_pos: Vector2 = Vector2.ZERO
var _tracked_ball_vel: Vector2 = Vector2.ZERO
var _has_ball_sample: bool = false
var _perceived_target_y: float = 0.0


func configure(arena: Arena, start_position: Vector2) -> void:
	_arena = arena
	global_position = start_position
	_perceived_target_y = start_position.y
	_has_ball_sample = false
	clamp_to_arena()


func set_active(enabled: bool) -> void:
	_active = enabled


func reset_to_center() -> void:
	if _arena != null:
		global_position.y = _arena.get_center().y
	_perceived_target_y = global_position.y
	_has_ball_sample = false


func update_ball_observation(ball_position: Vector2, ball_velocity: Vector2) -> void:
	_tracked_ball_pos = ball_position
	_tracked_ball_vel = ball_velocity
	_has_ball_sample = true


func get_side() -> int:
	return paddle_side


func get_half_height() -> float:
	return paddle_size.y * 0.5


func get_half_width() -> float:
	return paddle_size.x * 0.5


func clamp_to_arena() -> void:
	if _arena != null:
		global_position.y = _arena.clamp_paddle_y(global_position.y, get_half_height())


func _physics_process(delta: float) -> void:
	step_ai(delta)


func step_ai(delta: float) -> void:
	if not _active or _arena == null or delta <= 0.0:
		return

	var desired_y := _arena.get_center().y
	var move_speed := max_speed * idle_return_factor

	# Track the ball with smoothed reaction lag when heading toward the AI side (+X).
	if _has_ball_sample and _tracked_ball_vel.x > 0.0:
		desired_y = _tracked_ball_pos.y
		move_speed = max_speed

	var blend := clampf(reaction_smoothing * delta, 0.0, 1.0)
	_perceived_target_y = lerpf(_perceived_target_y, desired_y, blend)
	var target_y := _arena.clamp_paddle_y(_perceived_target_y, get_half_height())

	var diff := target_y - global_position.y
	if absf(diff) <= reaction_dead_zone:
		return

	global_position.y = move_toward(global_position.y, target_y, move_speed * delta)
	clamp_to_arena()
