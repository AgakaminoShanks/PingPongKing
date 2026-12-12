extends SceneTree
## Focused headless verification script for Stage 4A Campaign Architecture & Progression.
## Run with: godot --headless --path . --script res://tests/test_campaign.gd

const MAIN_SCENE_PATH := "res://scenes/main/main.tscn"
const TEST_SAVE_PATH := "user://test_campaign_stage4a.json"
const TEST_CORRUPT_SAVE_PATH := "user://test_campaign_stage4a_corrupt.json"
const TEST_BACKUP_SAVE_PATH := "user://test_campaign_stage4a_backup.json"
const TEST_NAV_SAVE_PATH := "user://test_campaign_stage4a_nav.json"
const MatchControllerScript := preload("res://scripts/game/match_controller.gd")


func _initialize() -> void:
	_run_all_tests.call_deferred()


func _run_all_tests() -> void:
	_cleanup_save_files()
	var passed := (
		_test_catalog_and_level_config_contracts()
		and _test_starter_locks_and_selection_guards()
		and _test_progression_unlock_replay_and_w10_boundary()
		and _test_persistence_validation_and_backup_recovery()
		and _test_end_to_end_navigation_and_match_lifecycle()
	)
	_cleanup_save_files()
	if passed:
		print("All Stage 4A campaign architecture & progression tests passed.")
	quit(0 if passed else 1)


func _cleanup_save_files() -> void:
	for base_path in [TEST_SAVE_PATH, TEST_CORRUPT_SAVE_PATH, TEST_BACKUP_SAVE_PATH, TEST_NAV_SAVE_PATH]:
		for path in [base_path, "%s.bak" % base_path, "%s.tmp" % base_path]:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _test_catalog_and_level_config_contracts() -> bool:
	var manager := CampaignManager.new(TEST_SAVE_PATH)
	var worlds := manager.get_worlds()

	# 1 & 2. Campaign definitions load cleanly and have exactly 10 worlds.
	if worlds.size() != 10:
		push_error("Expected exactly 10 worlds, got %d." % worlds.size())
		return false

	# 3. Each world has 10 levels (100 total), unique IDs, and full gameplay config contracts.
	var total_levels := 0
	var seen_level_ids: Dictionary = {}
	for i in range(worlds.size()):
		var world := worlds[i]
		if world == null:
			push_error("Encountered null world at index %d." % i)
			return false
		if world.world_order != i + 1:
			push_error("Expected world_order %d, got %d." % [i + 1, world.world_order])
			return false
		if world.get_level_count() != 10:
			push_error("Expected 10 levels in %s, got %d." % [world.world_id, world.get_level_count()])
			return false
		if i == 0 and world.is_placeholder:
			push_error("World 1 should be a functional non-placeholder example.")
			return false
		if i > 0 and not world.is_placeholder:
			push_error("World %d should be marked as placeholder for Stage 4A." % (i + 1))
			return false

		for j in range(world.levels.size()):
			var level := world.levels[j]
			if level == null or seen_level_ids.has(level.level_id):
				push_error("Invalid or duplicate level definition in %s." % world.world_id)
				return false
			var cfg := level.get_gameplay_config()
			if int(cfg["target_score"]) < 1 or str(cfg["opponent_name"]).is_empty():
				push_error("Missing target_score or opponent_name in %s." % level.level_id)
				return false
			if float(cfg["ai_max_speed"]) <= 0.0 or float(cfg["ball_starting_speed"]) <= 0.0:
				push_error("Invalid AI or ball speeds in %s." % level.level_id)
				return false
			if not level.is_objective_supported():
				push_error("Expected Stage 4A catalog level %s to use supported WIN_MATCH objective." % level.level_id)
				return false
			seen_level_ids[level.level_id] = true
			total_levels += 1

	if total_levels != 100:
		push_error("Expected 100 total campaign levels, got %d." % total_levels)
		return false

	# Verify unsupported objective metadata is explicitly distinguishable.
	var reserved_level := CampaignLevelData.new()
	reserved_level.objective_type = CampaignLevelData.ObjectiveType.WIN_QUICKLY
	if reserved_level.is_objective_supported():
		push_error("Reserved objective types must report is_objective_supported() == false.")
		return false

	return true


func _test_starter_locks_and_selection_guards() -> bool:
	_cleanup_save_files()
	var manager := CampaignManager.new(TEST_SAVE_PATH)

	# 4. New player starts unlocked at World 1, Level 1 only.
	if not manager.is_world_unlocked("world_01") or not manager.is_level_unlocked("w1_l01"):
		push_error("New player must start with world_01 and w1_l01 unlocked.")
		return false
	if manager.is_world_unlocked("world_02") or manager.is_level_unlocked("w1_l02") or manager.is_level_unlocked("w2_l01"):
		push_error("World 2 and levels beyond w1_l01 must start locked.")
		return false
	if manager.is_level_completed("w1_l01"):
		push_error("w1_l01 must not start completed.")
		return false

	# 5. Locked or unknown worlds/levels cannot be selected.
	if manager.select_world("world_02") or manager.select_world("world_99"):
		push_error("Locked or unknown worlds must not be selectable.")
		return false
	if manager.select_level("w1_l02") or manager.select_level("w2_l01") or manager.select_level("w99_l01"):
		push_error("Locked or unknown levels must not be selectable.")
		return false

	# Losing or tied score cannot record completion.
	var loss_res := manager.record_level_completion("w1_l01", 3, 5)
	if bool(loss_res["recorded"]) or manager.is_level_completed("w1_l01") or manager.is_level_unlocked("w1_l02"):
		push_error("Losing score must never record completion or unlock next level.")
		return false

	return true


func _test_progression_unlock_replay_and_w10_boundary() -> bool:
	_cleanup_save_files()
	var manager := CampaignManager.new(TEST_SAVE_PATH)

	# 6. Completing Level 1 unlocks Level 2.
	var res_l1 := manager.record_level_completion("w1_l01", 5, 2)
	if not bool(res_l1["recorded"]) or not bool(res_l1["saved"]) or not manager.is_level_completed("w1_l01"):
		push_error("Expected w1_l01 completion to be recorded and saved.")
		return false
	if not manager.is_level_unlocked("w1_l02") or str(res_l1["newly_unlocked_level_id"]) != "w1_l02":
		push_error("Expected completing w1_l01 to unlock w1_l02.")
		return false
	if manager.is_world_unlocked("world_02"):
		push_error("Completing w1_l01 must not unlock world_02.")
		return false

	# Complete levels 2..9 sequentially, then verify level 10 unlocks world_02 + w2_l01.
	for num in range(2, 10):
		var lvl_id := CampaignCatalog.format_level_id(1, num)
		manager.record_level_completion(lvl_id, 5, 3)

	if manager.is_world_unlocked("world_02"):
		push_error("world_02 must stay locked until w1_l10 is completed.")
		return false

	# 7. Completing Level 10 of World 1 unlocks World 2 Level 1.
	var res_l10 := manager.record_level_completion("w1_l10", 5, 4)
	if not manager.is_world_unlocked("world_02") or not manager.is_level_unlocked("w2_l01"):
		push_error("Expected completing w1_l10 to unlock world_02 and w2_l01.")
		return false
	if str(res_l10["newly_unlocked_world_id"]) != "world_02" or str(res_l10["newly_unlocked_level_id"]) != "w2_l01":
		push_error("Unexpected unlock metadata returned on w1_l10 completion: %s" % str(res_l10))
		return false

	# 8. Completed levels remain unlocked/replayable, and best score updates ONLY on better margin.
	if not manager.select_level("w1_l01"):
		push_error("Completed level w1_l01 must remain selectable for replay.")
		return false
	manager.record_level_completion("w1_l01", 5, 4) # worse margin than 5-2 -> must NOT overwrite 5-2
	var best_after_worse := manager.get_best_score("w1_l01")
	if int(best_after_worse.get("ai_score", -1)) != 2:
		push_error("Worse replay score (5-4) must not overwrite better best score (5-2).")
		return false

	manager.record_level_completion("w1_l01", 5, 0) # better margin -> updates 5-0
	if not manager.is_level_unlocked("w1_l02") or not manager.is_world_unlocked("world_02") or not manager.is_level_completed("w1_l10"):
		push_error("Replaying an earlier level must preserve all existing completions and unlocks.")
		return false
	var best_l1 := manager.get_best_score("w1_l01")
	if int(best_l1.get("player_score", 0)) != 5 or int(best_l1.get("ai_score", -1)) != 0:
		push_error("Expected replay with better margin (5-0) to update best score.")
		return false

	# Progress through all 100 levels to verify final boundary (w10_l10) creates no invalid world_11/w11_l01.
	for w_order in range(2, CampaignCatalog.TOTAL_WORLDS + 1):
		for l_num in range(1, CampaignCatalog.LEVELS_PER_WORLD + 1):
			var lvl := CampaignCatalog.format_level_id(w_order, l_num)
			var res := manager.record_level_completion(lvl, 5, 1)
			if not bool(res["recorded"]):
				push_error("Failed sequential completion at %s." % lvl)
				return false
			if w_order == 10 and l_num == 10:
				if not str(res["newly_unlocked_world_id"]).is_empty() or not str(res["newly_unlocked_level_id"]).is_empty():
					push_error("Completing final level w10_l10 must not invent out-of-range unlocks.")
					return false

	var total_prog := manager.get_total_progress()
	if int(total_prog["completed"]) != 100 or int(total_prog["total"]) != 100:
		push_error("Expected 100/100 completed after clearing all worlds, got %s." % str(total_prog))
		return false

	return true


func _test_persistence_validation_and_backup_recovery() -> bool:
	# 9. Saving and loading preserves all 100 completed states.
	var reloaded := CampaignManager.new(TEST_SAVE_PATH)
	if not reloaded.is_level_completed("w1_l01") or not reloaded.is_level_completed("w10_l10"):
		push_error("Reloaded CampaignManager did not preserve completed levels.")
		return false
	if not reloaded.is_world_unlocked("world_10") or not reloaded.is_level_unlocked("w10_l10"):
		push_error("Reloaded CampaignManager did not preserve unlocked World 10 progression.")
		return false

	# Reset restores starter defaults on both disk (primary + backup) and memory.
	if not reloaded.reset_progress():
		push_error("reset_progress() failed.")
		return false
	var after_reset := CampaignManager.new(TEST_SAVE_PATH)
	if after_reset.is_level_unlocked("w1_l02") or after_reset.is_world_unlocked("world_02") or after_reset.is_level_completed("w1_l01"):
		push_error("reset_progress() must restore starter locks and clear completions.")
		return false
	if FileAccess.file_exists("%s.bak" % TEST_SAVE_PATH):
		push_error("reset_progress() must clear stale backup file so old progress cannot resurrect.")
		return false

	# 10a. Corrupted / empty / wrong-type / incompatible-version primary files without backup:
	# must fall back safely in memory without overwriting the existing file on load.
	for bad_payload in ["", "{not valid json!!!", "[1,2,3]", "{\"version\": 99, \"unlocked_world_ids\": [\"world_01\"]}"]:
		var fw := FileAccess.open(TEST_CORRUPT_SAVE_PATH, FileAccess.WRITE)
		if fw == null:
			push_error("Failed writing corrupted test payload.")
			return false
		fw.store_string(bad_payload)
		fw.close()

		var corrupt_mgr := CampaignManager.new(TEST_CORRUPT_SAVE_PATH)
		if not corrupt_mgr.is_world_unlocked("world_01") or not corrupt_mgr.is_level_unlocked("w1_l01"):
			push_error("Corrupted save recovery must still provide starter unlocks.")
			return false
		if corrupt_mgr.is_world_unlocked("world_02") or corrupt_mgr.is_level_unlocked("w1_l02"):
			push_error("Corrupted save recovery must fall back to starter-only unlocks.")
			return false

		var fr := FileAccess.open(TEST_CORRUPT_SAVE_PATH, FileAccess.READ)
		var after_read := fr.get_as_text() if fr != null else ""
		if fr != null:
			fr.close()
		if after_read != bad_payload:
			push_error("Corrupted save file must not be overwritten during failed load.")
			return false

	# 10b. Sanitization of unknown IDs, duplicate entries, invalid best scores, and missing unlock consistency.
	var store := CampaignSaveStore.new(TEST_CORRUPT_SAVE_PATH)
	var dirty := {
		"version": 1.0,
		"unlocked_world_ids": ["world_01", "world_01", "unknown_world"],
		"unlocked_level_ids": ["w1_l01", "w1_l01", "unknown_level"],
		"completed_level_ids": ["w1_l01", "w1_l01", "fake_level"],
		"best_scores": {
			"w1_l01": {"player_score": 5.0, "ai_score": 2.0},
			"w1_l02": {"player_score": 5.0, "ai_score": 1.0}, # not completed -> must drop
			"w1_l03": {"player_score": 1.0, "ai_score": 5.0}, # loss -> must drop
		},
		"last_world_id": "unknown_world",
		"last_level_id": 123,
	}
	var valid_worlds := {"world_01": true, "world_02": true}
	var valid_levels := {"w1_l01": true, "w1_l02": true, "w1_l03": true, "w2_l01": true}
	var sanitized := store.sanitize_loaded_data(dirty, valid_worlds, valid_levels)
	if not (sanitized["unlocked_level_ids"] as Array).has("w1_l02"):
		push_error("Sanitizer must keep unlocked levels consistent with completed w1_l01.")
		return false
	if (sanitized["unlocked_world_ids"] as Array).size() != 1 or (sanitized["completed_level_ids"] as Array).size() != 1:
		push_error("Sanitizer must strip unknown IDs and deduplicate arrays.")
		return false
	var scores_dict := sanitized["best_scores"] as Dictionary
	if not scores_dict.has("w1_l01") or scores_dict.has("w1_l02") or scores_dict.has("w1_l03"):
		push_error("Sanitizer must discard invalid/uncompleted best_scores records.")
		return false

	# 10c. Backup recovery when primary save is interrupted / corrupted mid-write after prior valid saves.
	var backup_mgr := CampaignManager.new(TEST_BACKUP_SAVE_PATH)
	backup_mgr.record_level_completion("w1_l01", 5, 1)
	backup_mgr.record_level_completion("w1_l02", 5, 2)
	# Now primary has w1_l01+w1_l02 completed, and .bak holds previous valid w1_l01 state.
	var f_truncate := FileAccess.open(TEST_BACKUP_SAVE_PATH, FileAccess.WRITE)
	if f_truncate == null:
		push_error("Failed simulating partial write corruption.")
		return false
	f_truncate.store_string("{\"version\": 1, \"unlocked_world_ids\": ") # truncated write
	f_truncate.close()

	var recovered := CampaignManager.new(TEST_BACKUP_SAVE_PATH)
	if recovered.get_last_load_status() != "recovered_from_backup":
		push_error("Expected backup recovery status, got %s." % recovered.get_last_load_status())
		return false
	if not recovered.is_level_completed("w1_l01") or not recovered.is_level_unlocked("w1_l02"):
		push_error("Backup recovery failed to preserve prior valid w1_l01 completion and w1_l02 unlock.")
		return false

	return true


func _test_end_to_end_navigation_and_match_lifecycle() -> bool:
	_cleanup_save_files()
	var main_packed := load(MAIN_SCENE_PATH) as PackedScene
	if main_packed == null:
		push_error("Failed to load %s" % MAIN_SCENE_PATH)
		return false

	var main_node := main_packed.instantiate()
	if main_node == null:
		push_error("Failed to instantiate Main.")
		return false

	root.add_child(main_node)
	var manager: CampaignManager = main_node.configure_campaign_save_path(TEST_NAV_SAVE_PATH)

	# 11a. Quick Match launch and win must NOT update campaign progression.
	var menu := main_node.get_active_screen() as MainMenu
	if menu == null:
		push_error("Expected initial screen to be MainMenu.")
		root.remove_child(main_node)
		main_node.free()
		return false
	menu.trigger_quick_match()

	if main_node.get_child_count() != 1 or main_node.get_active_screen_type() != main_node.ScreenType.PONG_MATCH:
		push_error("Expected Quick Match transition to a single PongMatch.")
		root.remove_child(main_node)
		main_node.free()
		return false

	var quick_match := main_node.get_active_screen() as MatchController
	if quick_match.is_campaign_match():
		push_error("Quick Match must not report campaign match mode.")
		root.remove_child(main_node)
		main_node.free()
		return false

	for _p in range(5):
		if quick_match.state != MatchControllerScript.MatchState.PLAYING:
			quick_match.step_match(quick_match.point_pause_seconds + 0.1)
			quick_match.step_match(quick_match.serve_countdown_seconds + 0.1)
		quick_match.score_point(true)

	if manager.is_level_completed("w1_l01") or manager.is_level_unlocked("w1_l02"):
		push_error("Winning a Quick Match must NEVER modify campaign progression.")
		root.remove_child(main_node)
		main_node.free()
		return false

	quick_match.exit_to_menu_requested.emit()
	if main_node.get_child_count() != 1 or main_node.get_active_screen_type() != main_node.ScreenType.MAIN_MENU:
		push_error("Expected Quick Match exit to return to MainMenu.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# 12a. MainMenu -> WorldSelect -> verify 10 worlds and disabled locked world_02.
	(main_node.get_active_screen() as MainMenu).trigger_campaign()
	if main_node.get_child_count() != 1 or main_node.get_active_screen_type() != main_node.ScreenType.WORLD_SELECT:
		push_error("Expected Campaign button to open single WorldSelect screen.")
		root.remove_child(main_node)
		main_node.free()
		return false

	var world_select := main_node.get_active_screen() as WorldSelect
	var w1_btn := world_select.get_world_button("world_01")
	var w2_btn := world_select.get_world_button("world_02")
	if w1_btn == null or w2_btn == null or w1_btn.disabled or not w2_btn.disabled:
		push_error("Expected World 1 unlocked and World 2 disabled in WorldSelect.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if world_select.select_world_by_id("world_02"):
		push_error("Locked world_02 selection through WorldSelect must fail.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# WorldSelect -> LevelSelect (world_01).
	if not world_select.select_world_by_id("world_01"):
		push_error("Unlocked world_01 selection failed.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if main_node.get_child_count() != 1 or main_node.get_active_screen_type() != main_node.ScreenType.LEVEL_SELECT:
		push_error("Expected WorldSelect -> LevelSelect with a single child.")
		root.remove_child(main_node)
		main_node.free()
		return false

	var level_select := main_node.get_active_screen() as LevelSelect
	var l1_btn := level_select.get_level_button("w1_l01")
	var l2_btn := level_select.get_level_button("w1_l02")
	if l1_btn == null or l2_btn == null or l1_btn.disabled or not l2_btn.disabled:
		push_error("Expected w1_l01 unlocked and w1_l02 disabled in LevelSelect.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if level_select.select_level_slot("w1_l02"):
		push_error("Locked w1_l02 must not be selectable in LevelSelect.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# 11b. Launch Campaign level w1_l01 and verify level config propagation + single completion emission.
	if not level_select.play_selected_level():
		push_error("Expected play_selected_level() to launch w1_l01.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if main_node.get_child_count() != 1 or main_node.get_active_screen_type() != main_node.ScreenType.PONG_MATCH:
		push_error("Expected Campaign play to open a single PongMatch.")
		root.remove_child(main_node)
		main_node.free()
		return false

	var campaign_match := main_node.get_active_screen() as MatchController
	if not campaign_match.is_campaign_match() or campaign_match.campaign_level_id != "w1_l01":
		push_error("PongMatch did not retain campaign level context for w1_l01.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if campaign_match.opponent_name != "PUMPKIN ROOKIE":
		push_error("Expected w1_l01 opponent PUMPKIN ROOKIE, got %s." % campaign_match.opponent_name)
		root.remove_child(main_node)
		main_node.free()
		return false

	var ai_node := campaign_match.get_node_or_null("AIPaddle") as AIPaddle
	var ball_node := campaign_match.get_node_or_null("Ball") as Ball
	var l1_def := manager.get_level("w1_l01")
	if ai_node == null or ball_node == null or l1_def == null:
		push_error("Missing AIPaddle, Ball, or w1_l01 definition.")
		root.remove_child(main_node)
		main_node.free()
		return false
	var l1_cfg := l1_def.get_gameplay_config()
	if not is_equal_approx(ai_node.max_speed, float(l1_cfg["ai_max_speed"])) or not is_equal_approx(ball_node.starting_speed, float(l1_cfg["ball_starting_speed"])):
		push_error("Campaign level AI/ball tuning did not propagate to MatchController nodes.")
		root.remove_child(main_node)
		main_node.free()
		return false

	var completion_events := []
	campaign_match.campaign_match_completed.connect(func(w_id: String, l_id: String, won: bool, p_sc: int, a_sc: int) -> void:
		completion_events.append([w_id, l_id, won, p_sc, a_sc])
	)

	# Win w1_l01 -> completes w1_l01 exactly once and unlocks w1_l02.
	for _p in range(campaign_match.target_score):
		if campaign_match.state != MatchControllerScript.MatchState.PLAYING:
			campaign_match.step_match(campaign_match.point_pause_seconds + 0.1)
			campaign_match.step_match(campaign_match.serve_countdown_seconds + 0.1)
		campaign_match.score_point(true)
	campaign_match.score_point(true) # extra score call after match end must be ignored

	if completion_events.size() != 1:
		push_error("Expected campaign_match_completed to emit exactly once, got %d." % completion_events.size())
		root.remove_child(main_node)
		main_node.free()
		return false
	if not manager.is_level_completed("w1_l01") or not manager.is_level_unlocked("w1_l02"):
		push_error("Expected winning campaign w1_l01 to mark complete and unlock w1_l02.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Restarting campaign match preserves campaign context and resets scores cleanly without re-recording.
	campaign_match.start_new_match()
	if not campaign_match.is_campaign_match() or campaign_match.campaign_level_id != "w1_l01" or campaign_match.player_score != 0:
		push_error("Restarting campaign match lost campaign context or failed to reset score.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if completion_events.size() != 1:
		push_error("Restarting must not re-emit previous match result.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Exit Campaign match -> returns to LevelSelect with w1_l02 now unlocked.
	campaign_match.exit_to_menu_requested.emit()
	if main_node.get_child_count() != 1 or main_node.get_active_screen_type() != main_node.ScreenType.LEVEL_SELECT:
		push_error("Expected Campaign match exit to return to LevelSelect.")
		root.remove_child(main_node)
		main_node.free()
		return false

	level_select = main_node.get_active_screen() as LevelSelect
	if level_select.get_level_button("w1_l02").disabled:
		push_error("Expected w1_l02 button to be enabled after clearing w1_l01.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Losing a newly unlocked level (w1_l02) must NOT mark it complete or unlock w1_l03.
	if not level_select.select_level_slot("w1_l02") or not level_select.play_selected_level():
		push_error("Expected unlocked w1_l02 to be launchable.")
		root.remove_child(main_node)
		main_node.free()
		return false
	var l2_match := main_node.get_active_screen() as MatchController
	for _p in range(l2_match.target_score):
		if l2_match.state != MatchControllerScript.MatchState.PLAYING:
			l2_match.step_match(l2_match.point_pause_seconds + 0.1)
			l2_match.step_match(l2_match.serve_countdown_seconds + 0.1)
		l2_match.score_point(false)

	if manager.is_level_completed("w1_l02") or manager.is_level_unlocked("w1_l03"):
		push_error("Losing a campaign level must not complete it or unlock the next level.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# 12b. Return cleanly: Campaign Match -> LevelSelect -> WorldSelect -> MainMenu.
	l2_match.exit_to_menu_requested.emit()
	if main_node.get_child_count() != 1 or main_node.get_active_screen_type() != main_node.ScreenType.LEVEL_SELECT:
		push_error("Expected return to LevelSelect after loss.")
		root.remove_child(main_node)
		main_node.free()
		return false

	(main_node.get_active_screen() as LevelSelect).back_to_worlds_requested.emit()
	if main_node.get_child_count() != 1 or main_node.get_active_screen_type() != main_node.ScreenType.WORLD_SELECT:
		push_error("Expected LevelSelect back to return to WorldSelect.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Guard duplicate WorldSelect transition.
	main_node.show_world_select()
	if main_node.get_child_count() != 1:
		push_error("Repeated show_world_select() must not create duplicate children.")
		root.remove_child(main_node)
		main_node.free()
		return false

	(main_node.get_active_screen() as WorldSelect).back_to_menu_requested.emit()
	if main_node.get_child_count() != 1 or main_node.get_active_screen_type() != main_node.ScreenType.MAIN_MENU:
		push_error("Expected WorldSelect back to return to MainMenu.")
		root.remove_child(main_node)
		main_node.free()
		return false

	root.remove_child(main_node)
	main_node.free()
	return true
