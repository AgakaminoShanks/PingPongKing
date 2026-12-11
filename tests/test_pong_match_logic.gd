extends SceneTree
## Headless verification script for Stage 2 core Pong gameplay logic.
## Run with: godot --headless --path . --script res://tests/test_pong_match_logic.gd

const ArenaScript := preload("res://scripts/game/arena.gd")
const PlayerPaddleScript := preload("res://scripts/game/player_paddle.gd")
const AIPaddleScript := preload("res://scripts/game/ai_paddle.gd")
const BallScript := preload("res://scripts/game/ball.gd")
const MatchControllerScript := preload("res://scripts/game/match_controller.gd")


func _init() -> void:
	var passed := _run_all_tests()
	quit(0 if passed else 1)


func _run_all_tests() -> bool:
	if not _test_arena_and_player_paddle():
		return false
	if not _test_ai_paddle():
		return false
	if not _test_ball_bounce_and_speed():
		return false
	if not _test_match_controller_flow():
		return false
	print("All Stage 2 core Pong logic tests passed.")
	return true


func _test_arena_and_player_paddle() -> bool:
	var arena := ArenaScript.new()
	var paddle := PlayerPaddleScript.new()
	paddle.configure(arena, Vector2(28.0, arena.get_center().y))
	paddle.set_input_enabled(true)

	# Tap inside top HUD should be ignored so Pause button taps do not move paddle.
	paddle.apply_pointer_down(Vector2(180.0, 20.0), Vector2(0.5, 0.03))
	paddle.apply_pointer_drag(Vector2(180.0, 20.0), Vector2(0.5, 0.03))
	paddle._physics_process(0.1)
	if not is_equal_approx(paddle.global_position.y, arena.get_center().y):
		push_error("Expected HUD tap to not move player paddle.")
		return false

	# Dragging down to bottom edge clamps inside arena bottom wall.
	paddle.apply_pointer_down(Vector2(180.0, 358.0), Vector2(0.5, 0.56))
	paddle.apply_pointer_drag(Vector2(180.0, 640.0), Vector2(0.5, 1.0))
	for _i in range(20):
		paddle._physics_process(0.05)
	var expected_max_y := arena.get_bottom_y() - paddle.get_half_height()
	if not is_equal_approx(paddle.global_position.y, expected_max_y):
		push_error("Expected paddle to clamp at bottom arena boundary.")
		return false

	# Releasing finger must not jump the paddle.
	var before_release_y := paddle.global_position.y
	paddle.apply_pointer_up()
	paddle._physics_process(0.1)
	if not is_equal_approx(paddle.global_position.y, before_release_y):
		push_error("Expected paddle position to remain unchanged after pointer release.")
		return false

	paddle.free()
	arena.free()
	return true


func _test_ai_paddle() -> bool:
	var arena := ArenaScript.new()
	var ai := AIPaddleScript.new()
	ai.configure(arena, Vector2(332.0, arena.get_center().y))
	ai.set_active(true)

	var start_y := ai.global_position.y
	ai.update_ball_observation(Vector2(200.0, start_y + 120.0), Vector2(220.0, 0.0))
	ai.step_ai(0.1)
	var moved_delta := ai.global_position.y - start_y
	if moved_delta <= 0.0 or moved_delta > ai.max_speed * 0.1 + 0.01:
		push_error("Expected AI paddle to move smoothly within max_speed toward incoming ball.")
		return false

	# Within dead zone, AI should hold steady.
	var near_ball_y := ai.global_position.y + (ai.reaction_dead_zone * 0.5)
	var before_dead_zone_y := ai.global_position.y
	ai.update_ball_observation(Vector2(250.0, near_ball_y), Vector2(220.0, 0.0))
	ai.step_ai(0.1)
	if not is_equal_approx(ai.global_position.y, before_dead_zone_y):
		push_error("Expected AI paddle to stay still within reaction dead zone.")
		return false

	ai.free()
	arena.free()
	return true


func _test_ball_bounce_and_speed() -> bool:
	var arena := ArenaScript.new()
	var ball := BallScript.new()
	ball.configure(arena)

	# Center hit on left paddle should produce horizontal rebound (+1, 0).
	ball.global_position = Vector2(38.0, 358.0)
	var center_dir := ball.compute_paddle_bounce(358.0, 34.0, -1)
	if not center_dir.is_equal_approx(Vector2(1.0, 0.0)):
		push_error("Expected horizontal rebound when hitting exact paddle center.")
		return false

	# Lower-end hit on left paddle should bounce downward at steeper angle.
	ball.global_position = Vector2(38.0, 392.0)
	var edge_dir := ball.compute_paddle_bounce(358.0, 34.0, -1)
	if edge_dir.x <= 0.0 or edge_dir.y <= 0.4:
		push_error("Expected steeper downward-right rebound near bottom edge of left paddle.")
		return false

	# Serve launch starts at starting_speed toward requested direction.
	ball.launch_serve(1, 1.0)
	if not is_equal_approx(ball.get_current_speed(), ball.starting_speed) or ball.velocity.x <= 0.0:
		push_error("Expected serve launch toward AI (+X) at starting_speed.")
		return false

	ball.free()
	arena.free()
	return true


func _test_match_controller_flow() -> bool:
	var match_ctrl := MatchControllerScript.new()
	var arena := ArenaScript.new()
	var player := PlayerPaddleScript.new()
	var ai := AIPaddleScript.new()
	var ball := BallScript.new()

	match_ctrl.target_score = 5
	match_ctrl.serve_countdown_seconds = 0.2
	match_ctrl.point_pause_seconds = 0.1
	match_ctrl.setup_dependencies(arena, player, ai, ball)
	match_ctrl.start_new_match()

	if match_ctrl.state != MatchControllerScript.MatchState.READY_SERVE:
		push_error("Expected initial state READY_SERVE.")
		return false

	# Advance past serve countdown -> PLAYING, first serve goes toward AI (+X).
	match_ctrl.step_match(0.25)
	if match_ctrl.state != MatchControllerScript.MatchState.PLAYING:
		push_error("Expected state PLAYING after serve countdown.")
		return false
	if ball.velocity.x <= 0.0:
		push_error("Expected first serve to travel toward AI (+X).")
		return false

	# Pause should block scoring and ball activity.
	match_ctrl.pause_match()
	if match_ctrl.state != MatchControllerScript.MatchState.PAUSED or ball.is_active():
		push_error("Expected PAUSED state with inactive ball.")
		return false
	match_ctrl.score_point(true)
	if match_ctrl.player_score != 0:
		push_error("Scoring must not occur while paused.")
		return false
	match_ctrl.resume_match()
	if match_ctrl.state != MatchControllerScript.MatchState.PLAYING or not ball.is_active():
		push_error("Expected PLAYING state and active ball after resume.")
		return false

	# AI scores a point -> next serve should travel toward Player (-X).
	match_ctrl.score_point(false)
	if match_ctrl.ai_score != 1 or match_ctrl.state != MatchControllerScript.MatchState.POINT_SCORED:
		push_error("Expected AI score 1 and POINT_SCORED state.")
		return false
	match_ctrl.step_match(0.15)
	match_ctrl.step_match(0.25)
	if match_ctrl.state != MatchControllerScript.MatchState.PLAYING or ball.velocity.x >= 0.0:
		push_error("Expected serve after player conceded point to travel toward Player (-X).")
		return false

	# Player reaches target_score (5) -> PLAYER_WON and ball stops.
	for _p in range(5):
		if match_ctrl.state != MatchControllerScript.MatchState.PLAYING:
			match_ctrl.step_match(0.15)
			match_ctrl.step_match(0.25)
		match_ctrl.score_point(true)

	if match_ctrl.state != MatchControllerScript.MatchState.PLAYER_WON or match_ctrl.player_score != 5:
		push_error("Expected PLAYER_WON state at target score 5.")
		return false
	if ball.is_active():
		push_error("Ball must be inactive after match end.")
		return false

	# Restart resets scores cleanly and enters READY_SERVE.
	match_ctrl.start_new_match()
	if match_ctrl.player_score != 0 or match_ctrl.ai_score != 0 or match_ctrl.state != MatchControllerScript.MatchState.READY_SERVE:
		push_error("Expected clean reset on start_new_match().")
		return false

	ball.free()
	ai.free()
	player.free()
	arena.free()
	match_ctrl.free()
	return true
