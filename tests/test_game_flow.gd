extends SceneTree
## Headless verification script for Stage 3B end-to-end application navigation.
## Run with: godot --headless --path . --script res://tests/test_game_flow.gd

const MAIN_SCENE_PATH := "res://scenes/main/main.tscn"
const MatchControllerScript := preload("res://scripts/game/match_controller.gd")


func _initialize() -> void:
	_run_all_tests.call_deferred()


func _run_all_tests() -> void:
	var passed := _verify_stage_3b_flow()
	if passed:
		print("All Stage 3B application navigation tests passed.")
	quit(0 if passed else 1)


func _verify_stage_3b_flow() -> bool:
	var main_packed := load(MAIN_SCENE_PATH) as PackedScene
	if main_packed == null:
		push_error("Failed to load %s" % MAIN_SCENE_PATH)
		return false

	var main_node := main_packed.instantiate()
	if main_node == null:
		push_error("Failed to instantiate %s" % MAIN_SCENE_PATH)
		return false

	root.add_child(main_node)

	# 1. Boot into MainMenu with single active screen.
	if main_node.get_child_count() != 1 or main_node.get_active_screen_type() != main_node.ScreenType.MAIN_MENU:
		push_error("Expected Main to boot with a single MainMenu active screen.")
		main_node.free()
		return false

	# 2. Main Menu -> Quick Match -> PongMatch.
	var menu := main_node.get_active_screen() as MainMenu
	if menu == null:
		push_error("Expected active screen to be MainMenu.")
		main_node.free()
		return false
	menu.trigger_quick_match()

	if main_node.get_child_count() != 1 or main_node.get_active_screen_type() != main_node.ScreenType.PONG_MATCH:
		push_error("Expected Quick Match to transition to a single PongMatch active screen.")
		main_node.free()
		return false

	# Guard against duplicate PongMatch instances on repeated requests.
	main_node.show_pong_match()
	if main_node.get_child_count() != 1:
		push_error("Repeated show_pong_match() must not create duplicate screens.")
		main_node.free()
		return false

	var match_ctrl := main_node.get_active_screen() as MatchController
	if match_ctrl == null:
		push_error("Expected active screen to be MatchController.")
		main_node.free()
		return false
	if match_ctrl.opponent_name != "TRAINING BOT" or match_ctrl.target_score != 5:
		push_error("Unexpected match defaults; expected VS TRAINING BOT first to 5.")
		main_node.free()
		return false

	var hud := match_ctrl.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	if hud == null:
		push_error("Missing MatchHUD inside PongMatch.")
		main_node.free()
		return false

	var pause_overlay := hud.get_node_or_null("%PauseOverlay") as Control
	var result_overlay := hud.get_node_or_null("%ResultOverlay") as Control
	var result_title := hud.get_node_or_null("%ResultTitleLabel") as Label
	var final_score := hud.get_node_or_null("%FinalScoreLabel") as Label
	if pause_overlay == null or result_overlay == null or result_title == null or final_score == null:
		push_error("Missing PauseOverlay or ResultOverlay nodes inside MatchHUD.")
		main_node.free()
		return false

	# 3. Advance serve countdown -> PLAYING, then Pause -> Resume.
	match_ctrl.step_match(match_ctrl.serve_countdown_seconds + 0.1)
	if match_ctrl.state != MatchControllerScript.MatchState.PLAYING:
		push_error("Expected match state PLAYING after serve countdown.")
		main_node.free()
		return false

	hud.pause_pressed.emit()
	if match_ctrl.state != MatchControllerScript.MatchState.PAUSED or not pause_overlay.visible:
		push_error("Expected PAUSED state and visible PauseOverlay on pause.")
		main_node.free()
		return false

	hud.resume_pressed.emit()
	if match_ctrl.state != MatchControllerScript.MatchState.PLAYING or pause_overlay.visible:
		push_error("Expected PLAYING state and hidden PauseOverlay on resume.")
		main_node.free()
		return false

	# 4. Score a point, then Pause -> Restart Match resets scores cleanly.
	match_ctrl.score_point(true)
	if match_ctrl.player_score != 1:
		push_error("Expected player_score == 1 before testing restart.")
		main_node.free()
		return false

	hud.pause_pressed.emit()
	hud.restart_pressed.emit()
	if match_ctrl.player_score != 0 or match_ctrl.ai_score != 0 or pause_overlay.visible or match_ctrl.state != MatchControllerScript.MatchState.READY_SERVE:
		push_error("Expected Restart Match from Pause to reset scores and enter READY_SERVE.")
		main_node.free()
		return false

	# 5. Pause -> Return to Main Menu.
	hud.pause_pressed.emit()
	hud.menu_pressed.emit()
	if main_node.get_child_count() != 1 or main_node.get_active_screen_type() != main_node.ScreenType.MAIN_MENU:
		push_error("Expected Pause -> Main Menu to return cleanly to a single MainMenu screen.")
		main_node.free()
		return false

	# 6. Relaunch from Main Menu -> Complete Match (Win) -> Results -> Play Again.
	menu = main_node.get_active_screen() as MainMenu
	menu.trigger_quick_match()
	if main_node.get_child_count() != 1 or main_node.get_active_screen_type() != main_node.ScreenType.PONG_MATCH:
		push_error("Expected second Quick Match transition to succeed cleanly.")
		main_node.free()
		return false

	match_ctrl = main_node.get_active_screen() as MatchController
	hud = match_ctrl.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	result_overlay = hud.get_node_or_null("%ResultOverlay") as Control
	result_title = hud.get_node_or_null("%ResultTitleLabel") as Label
	final_score = hud.get_node_or_null("%FinalScoreLabel") as Label

	for _p in range(5):
		if match_ctrl.state != MatchControllerScript.MatchState.PLAYING:
			match_ctrl.step_match(match_ctrl.point_pause_seconds + 0.1)
			match_ctrl.step_match(match_ctrl.serve_countdown_seconds + 0.1)
		match_ctrl.score_point(true)

	if match_ctrl.state != MatchControllerScript.MatchState.PLAYER_WON or not result_overlay.visible:
		push_error("Expected PLAYER_WON and visible ResultOverlay after reaching 5 points.")
		main_node.free()
		return false
	if result_title.text != "YOU WIN!" or final_score.text != "FINAL SCORE  5 - 0":
		push_error("Unexpected Results screen victory copy: %s / %s" % [result_title.text, final_score.text])
		main_node.free()
		return false

	hud.restart_pressed.emit()
	if match_ctrl.player_score != 0 or match_ctrl.ai_score != 0 or result_overlay.visible or match_ctrl.state != MatchControllerScript.MatchState.READY_SERVE:
		push_error("Expected Play Again from Results screen to start a fresh match.")
		main_node.free()
		return false

	# 7. Complete Match (Loss) -> Results -> Main Menu.
	for _p in range(5):
		if match_ctrl.state != MatchControllerScript.MatchState.PLAYING:
			match_ctrl.step_match(match_ctrl.point_pause_seconds + 0.1)
			match_ctrl.step_match(match_ctrl.serve_countdown_seconds + 0.1)
		match_ctrl.score_point(false)

	if match_ctrl.state != MatchControllerScript.MatchState.PLAYER_LOST or not result_overlay.visible:
		push_error("Expected PLAYER_LOST and visible ResultOverlay when AI reaches 5 points.")
		main_node.free()
		return false
	if result_title.text != "AI WINS!" or final_score.text != "FINAL SCORE  0 - 5":
		push_error("Unexpected Results screen defeat copy: %s / %s" % [result_title.text, final_score.text])
		main_node.free()
		return false

	hud.menu_pressed.emit()
	if main_node.get_child_count() != 1 or main_node.get_active_screen_type() != main_node.ScreenType.MAIN_MENU:
		push_error("Expected Results -> Main Menu to return cleanly to MainMenu.")
		main_node.free()
		return false

	# 8. Repeated navigation stability check.
	for _cycle in range(3):
		(main_node.get_active_screen() as MainMenu).trigger_quick_match()
		if main_node.get_child_count() != 1 or main_node.get_active_screen_type() != main_node.ScreenType.PONG_MATCH:
			push_error("Duplicate or broken screen during repeated Quick Match navigation.")
			main_node.free()
			return false
		(main_node.get_active_screen() as MatchController).exit_to_menu_requested.emit()
		if main_node.get_child_count() != 1 or main_node.get_active_screen_type() != main_node.ScreenType.MAIN_MENU:
			push_error("Duplicate or broken screen during repeated Main Menu navigation.")
			main_node.free()
			return false

	root.remove_child(main_node)
	main_node.free()
	return true
