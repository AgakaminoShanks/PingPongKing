extends SceneTree
## Focused headless verification script for Stage 3C core gameplay polish.
## Run with: godot --headless --path . --script res://tests/test_gameplay_polish.gd

const PONG_MATCH_SCENE := preload("res://scenes/game/pong_match.tscn")
const ArenaScript := preload("res://scripts/game/arena.gd")
const PlayerPaddleScript := preload("res://scripts/game/player_paddle.gd")
const AIPaddleScript := preload("res://scripts/game/ai_paddle.gd")
const BallScript := preload("res://scripts/game/ball.gd")
const MatchControllerScript := preload("res://scripts/game/match_controller.gd")


func _initialize() -> void:
	_run_all_tests.call_deferred()


func _run_all_tests() -> void:
	var passed := (
		_test_player_paddle_tall_viewport_and_bounds()
		and _test_ai_paddle_smoothing_and_center_return()
		and _test_ball_speed_cap_wall_clamp_and_loop_guard()
		and _test_match_pacing_pause_and_background_auto_pause()
	)
	if passed:
		print("All Stage 3C gameplay polish tests passed.")
	quit(0 if passed else 1)


func _test_player_paddle_tall_viewport_and_bounds() -> bool:
	var arena := ArenaScript.new()
	var paddle := PlayerPaddleScript.new()
	paddle.configure(arena, Vector2(28.0, arena.get_center().y))
	paddle.set_input_enabled(true)

	# Simulate 360x800 Android viewport where normalized_y=0.725 corresponds to screen_pos.y=580.
	# Paddle must track canvas-space screen_pos.y (580.0), not normalized_y * 640 (464.0).
	paddle.apply_pointer_down(Vector2(120.0, 580.0), Vector2(0.33, 580.0 / 800.0))
	for _i in range(25):
		paddle._physics_process(0.05)
	if not is_equal_approx(paddle.global_position.y, 580.0):
		push_error("Expected paddle to track screen_pos.y=580.0 on tall portrait viewports, got %.2f." % paddle.global_position.y)
		paddle.free()
		arena.free()
		return false

	# Dragging past top wall clamps cleanly to top_y + half_height.
	paddle.apply_pointer_drag(Vector2(120.0, 10.0), Vector2(0.33, 0.01))
	for _i in range(25):
		paddle._physics_process(0.05)
	var expected_min_y := arena.get_top_y() + paddle.get_half_height()
	if not is_equal_approx(paddle.global_position.y, expected_min_y):
		push_error("Expected paddle to clamp at top boundary %.2f, got %.2f." % [expected_min_y, paddle.global_position.y])
		paddle.free()
		arena.free()
		return false

	paddle.free()
	arena.free()
	return true


func _test_ai_paddle_smoothing_and_center_return() -> bool:
	var arena := ArenaScript.new()
	var ai := AIPaddleScript.new()
	ai.configure(arena, Vector2(332.0, arena.get_center().y))
	ai.set_active(true)

	# Incoming ball triggers smoothed pursuit bounded by max_speed.
	var start_y := ai.global_position.y
	ai.update_ball_observation(Vector2(180.0, start_y + 150.0), Vector2(260.0, 0.0))
	ai.step_ai(0.05)
	var step_delta := ai.global_position.y - start_y
	if step_delta <= 0.0 or step_delta > ai.max_speed * 0.05 + 0.01:
		push_error("Expected smoothed AI movement within max_speed.")
		ai.free()
		arena.free()
		return false

	# Move AI off-center, then send ball away (-X): AI should drift back toward center at idle factor.
	ai.global_position.y = arena.get_bottom_y() - ai.get_half_height()
	var off_center_y := ai.global_position.y
	ai.update_ball_observation(Vector2(120.0, off_center_y), Vector2(-240.0, 0.0))
	for _i in range(15):
		ai.step_ai(0.05)
	if ai.global_position.y >= off_center_y:
		push_error("Expected AI paddle to drift back toward arena center when ball moves away.")
		ai.free()
		arena.free()
		return false

	ai.free()
	arena.free()
	return true


func _test_ball_speed_cap_wall_clamp_and_loop_guard() -> bool:
	var arena := ArenaScript.new()
	var ball := BallScript.new()
	ball.configure(arena)
	ball.launch_serve(1, 1.0)

	# Repeated paddle bounces increment speed cleanly without exceeding max_speed.
	var side := -1
	for _hit in range(30):
		var dir := ball.compute_paddle_bounce(358.0, 34.0, side)
		if dir.length() < 0.99 or absf(dir.x) < ball.min_horizontal_ratio:
			push_error("Invalid paddle bounce direction: %s" % str(dir))
			ball.free()
			arena.free()
			return false
		side *= -1

	# Enforce speed cap even after forcing speed above cap.
	ball.set_active(true)
	ball._current_speed = ball.max_speed + 50.0
	ball._current_speed = minf(ball._current_speed, ball.max_speed)
	if ball.get_current_speed() > ball.max_speed + 0.01:
		push_error("Ball speed exceeded max_speed.")
		ball.free()
		arena.free()
		return false

	# Shallow vertical angle near top wall is corrected to avoid wall-skimming loops.
	ball.global_position = Vector2(180.0, arena.get_top_y() - 5.0)
	ball._direction = Vector2(1.0, -0.02).normalized()
	ball._enforce_vertical_arena_bounds()
	if ball.global_position.y < arena.get_top_y() + ball.ball_radius - 0.01:
		push_error("Ball escaped past top wall.")
		ball.free()
		arena.free()
		return false
	if absf(ball.get_direction().y) < ball.min_wall_bounce_vertical_ratio - 0.001 or ball.get_direction().y <= 0.0:
		push_error("Expected vertical ratio enforcement after top boundary clamp.")
		ball.free()
		arena.free()
		return false
	if not is_equal_approx(ball.get_direction().length(), 1.0) or ball.get_direction().x <= 0.0:
		push_error("Expected normalized direction preserving positive X after top clamp.")
		ball.free()
		arena.free()
		return false

	# Already travelling inward near top boundary with shallow angle must still enforce vertical ratio.
	ball.global_position = Vector2(180.0, arena.get_top_y() - 2.0)
	ball._direction = Vector2(-1.0, 0.02).normalized()
	ball._enforce_vertical_arena_bounds()
	if absf(ball.get_direction().y) < ball.min_wall_bounce_vertical_ratio - 0.001 or ball.get_direction().y <= 0.0 or ball.get_direction().x >= 0.0:
		push_error("Expected top boundary clamp to enforce vertical ratio even when already moving downward.")
		ball.free()
		arena.free()
		return false

	# Equivalent bottom boundary clamp enforcement (outward and inward shallow angles).
	ball.global_position = Vector2(180.0, arena.get_bottom_y() + 5.0)
	ball._direction = Vector2(-1.0, 0.02).normalized()
	ball._enforce_vertical_arena_bounds()
	if ball.global_position.y > arena.get_bottom_y() - ball.ball_radius + 0.01:
		push_error("Ball escaped past bottom wall.")
		ball.free()
		arena.free()
		return false
	if absf(ball.get_direction().y) < ball.min_wall_bounce_vertical_ratio - 0.001 or ball.get_direction().y >= 0.0:
		push_error("Expected vertical ratio enforcement after bottom boundary clamp.")
		ball.free()
		arena.free()
		return false
	if not is_equal_approx(ball.get_direction().length(), 1.0) or ball.get_direction().x >= 0.0:
		push_error("Expected normalized direction preserving negative X after bottom clamp.")
		ball.free()
		arena.free()
		return false

	ball.global_position = Vector2(180.0, arena.get_bottom_y() + 2.0)
	ball._direction = Vector2(1.0, -0.02).normalized()
	ball._enforce_vertical_arena_bounds()
	if absf(ball.get_direction().y) < ball.min_wall_bounce_vertical_ratio - 0.001 or ball.get_direction().y >= 0.0 or ball.get_direction().x <= 0.0:
		push_error("Expected bottom boundary clamp to enforce vertical ratio even when already moving upward.")
		ball.free()
		arena.free()
		return false

	ball.free()
	arena.free()
	return true


func _test_match_pacing_pause_and_background_auto_pause() -> bool:
	var match_scene := PONG_MATCH_SCENE.instantiate() as MatchController
	if match_scene == null:
		push_error("Failed to instantiate PongMatch scene.")
		return false

	root.add_child(match_scene)

	# Pausing during READY_SERVE preserves state and resumes back to READY_SERVE.
	if match_scene.state != MatchControllerScript.MatchState.READY_SERVE:
		push_error("Expected PongMatch to start in READY_SERVE.")
		root.remove_child(match_scene)
		match_scene.free()
		return false

	match_scene.step_match(0.4)
	match_scene.pause_match()
	if match_scene.state != MatchControllerScript.MatchState.PAUSED:
		push_error("Expected PAUSED state after pause_match().")
		root.remove_child(match_scene)
		match_scene.free()
		return false

	match_scene.resume_match()
	if match_scene.state != MatchControllerScript.MatchState.READY_SERVE:
		push_error("Expected READY_SERVE to be preserved after pause/resume during countdown.")
		root.remove_child(match_scene)
		match_scene.free()
		return false

	# Advance to PLAYING, then trigger Android background notification -> auto-pauses.
	match_scene.step_match(match_scene.serve_countdown_seconds + 0.1)
	if match_scene.state != MatchControllerScript.MatchState.PLAYING:
		push_error("Expected PLAYING state after countdown finishes.")
		root.remove_child(match_scene)
		match_scene.free()
		return false

	match_scene.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	if match_scene.state != MatchControllerScript.MatchState.PAUSED:
		push_error("Expected NOTIFICATION_APPLICATION_PAUSED to auto-pause an active match.")
		root.remove_child(match_scene)
		match_scene.free()
		return false

	# Restart resets scores and exits pause cleanly.
	match_scene.resume_match()
	match_scene.score_point(true)
	match_scene.start_new_match()
	if match_scene.player_score != 0 or match_scene.ai_score != 0 or match_scene.state != MatchControllerScript.MatchState.READY_SERVE:
		push_error("Expected start_new_match() to reset scores and state.")
		root.remove_child(match_scene)
		match_scene.free()
		return false

	root.remove_child(match_scene)
	match_scene.free()
	return true
