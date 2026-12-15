extends SceneTree
## Focused headless verification script for Stage 4A/4B Campaign & World Theme Architecture.
## Run with: godot --headless --path . --script res://tests/test_campaign.gd

const MAIN_SCENE_PATH := "res://scenes/main/main.tscn"
const PONG_MATCH_SCENE_PATH := "res://scenes/game/pong_match.tscn"
const TEST_SAVE_PATH := "user://test_campaign_stage4a.json"
const TEST_CORRUPT_SAVE_PATH := "user://test_campaign_stage4a_corrupt.json"
const TEST_BACKUP_SAVE_PATH := "user://test_campaign_stage4a_backup.json"
const TEST_NAV_SAVE_PATH := "user://test_campaign_stage4a_nav.json"
const TEST_COMPAT_SAVE_PATH := "user://test_campaign_stage4b_compat.json"
const TEST_STAGE4D_SAVE_PATH := "user://test_campaign_stage4d.json"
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
		and _test_stage_4b_themes_and_world_1()
		and _test_stage_4d_objectives_and_ai()
		and _test_stage_4e_powerup_campaign_isolation()
		and _test_stage_4f1_boss_compatibility()
		and _test_end_to_end_navigation_and_match_lifecycle()
	)
	_cleanup_save_files()
	if passed:
		print("All Stage 4A, 4B, 4C, 4D, 4E & 4F-1 campaign tests passed.")
	quit(0 if passed else 1)


func _cleanup_save_files() -> void:
	for base_path in [TEST_SAVE_PATH, TEST_CORRUPT_SAVE_PATH, TEST_BACKUP_SAVE_PATH, TEST_NAV_SAVE_PATH, TEST_COMPAT_SAVE_PATH, TEST_STAGE4D_SAVE_PATH]:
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
		if (i == 0 or i == 1) and world.is_placeholder:
			push_error("World %d should be a non-placeholder world." % (i + 1))
			return false
		if i > 1 and not world.is_placeholder:
			push_error("World %d should be marked as placeholder." % (i + 1))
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
	reserved_level.objective_type = CampaignLevelData.ObjectiveType.RESERVED_UNSUPPORTED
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
	if quick_match.get_active_theme_id() != WorldThemeCatalog.QUICK_MATCH_THEME_ID or quick_match.get_active_environment_id() != WorldThemeCatalog.QUICK_MATCH_ENV_ID:
		push_error("Quick Match must stay isolated on neutral arcade theme.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if quick_match.get_theme_renderer() == null or quick_match.get_theme_renderer().visible:
		push_error("Quick Match WorldThemeRenderer must remain hidden.")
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
	if campaign_match.opponent_name != "DOCKING DRONE":
		push_error("Expected w1_l01 opponent DOCKING DRONE, got %s." % campaign_match.opponent_name)
		root.remove_child(main_node)
		main_node.free()
		return false
	if campaign_match.get_active_theme_id() != WorldThemeCatalog.WORLD_1_THEME_ID or campaign_match.get_active_environment_id() != "w1_docking_bay":
		push_error("Expected w1_l01 Alien Spaceship docking bay theme, got %s / %s." % [campaign_match.get_active_theme_id(), campaign_match.get_active_environment_id()])
		root.remove_child(main_node)
		main_node.free()
		return false
	if campaign_match.get_theme_renderer() == null or not campaign_match.get_theme_renderer().visible:
		push_error("Expected WorldThemeRenderer to be visible during World 1 campaign match.")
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


func _test_stage_4b_themes_and_world_1() -> bool:
	_cleanup_save_files()
	var manager := CampaignManager.new(TEST_COMPAT_SAVE_PATH)
	var world_1 := manager.get_world("world_01")
	if world_1 == null:
		push_error("Missing world_01 in CampaignManager.")
		return false
	if world_1.world_name != "Alien Spaceship" or world_1.theme_id != WorldThemeCatalog.WORLD_1_THEME_ID or world_1.is_placeholder:
		push_error("world_01 metadata did not match Alien Spaceship requirements.")
		return false

	var w1_theme := WorldThemeCatalog.get_theme_for_world("world_01")
	if w1_theme == null or w1_theme.theme_id != WorldThemeCatalog.WORLD_1_THEME_ID:
		push_error("WorldThemeCatalog failed to load alien_spaceship theme for world_01.")
		return false
	if w1_theme.get_environment_ids().size() != 10:
		push_error("Expected 10 World 1 environment configs, got %d." % w1_theme.get_environment_ids().size())
		return false

	# Verify all 10 World 1 levels have distinct names, opponents, environments, variants, and progressive tuning.
	var seen_envs: Dictionary = {}
	var seen_names: Dictionary = {}
	var seen_opponents: Dictionary = {}
	var prev_ai_speed := 0.0
	var prev_ball_speed := 0.0
	var prev_dead_zone := 999.0

	for idx in range(world_1.levels.size()):
		var lvl := world_1.levels[idx]
		var expected_env := WorldThemeCatalog.WORLD_1_ENVIRONMENT_IDS[idx]
		if lvl.environment_id != expected_env or not WorldThemeCatalog.validate_environment_id("world_01", lvl.environment_id):
			push_error("Invalid environment_id on %s: %s" % [lvl.level_id, lvl.environment_id])
			return false
		if seen_envs.has(lvl.environment_id) or seen_names.has(lvl.level_name) or seen_opponents.has(lvl.get_opponent_name()):
			push_error("Duplicate environment, level name, or opponent detected at %s." % lvl.level_id)
			return false
		seen_envs[lvl.environment_id] = true
		seen_names[lvl.level_name] = true
		seen_opponents[lvl.get_opponent_name()] = true

		var cfg := lvl.get_gameplay_config()
		var ai_spd := float(cfg["ai_max_speed"])
		var ball_spd := float(cfg["ball_starting_speed"])
		var dead_z := float(cfg["ai_dead_zone"])
		if ai_spd <= prev_ai_speed or ball_spd <= prev_ball_speed or dead_z > prev_dead_zone:
			push_error("Expected progressive difficulty scaling at %s." % lvl.level_id)
			return false
		prev_ai_speed = ai_spd
		prev_ball_speed = ball_spd
		prev_dead_zone = dead_z

		if idx < 9 and lvl.target_score != 5:
			push_error("Expected World 1 level %d target_score == 5." % (idx + 1))
			return false
		if idx == 9 and (lvl.target_score != 7 or lvl.get_opponent_name() != "THE XENO OVERLORD"):
			push_error("Expected w1_l10 boss encounter THE XENO OVERLORD with target_score == 7.")
			return false

	# Fallback safety checks for unknown environment / placeholder world / empty world.
	var fallback_env := WorldThemeCatalog.resolve_presentation("world_01", "missing_env_id")
	if not w1_theme.has_environment(str(fallback_env["environment_id"])):
		push_error("Unknown environment fallback failed for world_01.")
		return false
	var w2_pres := WorldThemeCatalog.resolve_presentation("world_02", "")
	if (w2_pres["theme"] as WorldThemeData).theme_id != WorldThemeCatalog.WORLD_2_THEME_ID:
		push_error("Expected Power Plant theme for world_02.")
		return false
	var w3_pres := WorldThemeCatalog.resolve_presentation("world_03", "")
	if (w3_pres["theme"] as WorldThemeData).theme_id != "placeholder_world_03":
		push_error("Expected placeholder theme for world_03.")
		return false
	var qm_pres := WorldThemeCatalog.resolve_presentation("", "")
	if (qm_pres["theme"] as WorldThemeData).theme_id != WorldThemeCatalog.QUICK_MATCH_THEME_ID:
		push_error("Expected arcade_classic Quick Match fallback theme.")
		return false

	# Scene-level verification across Quick Match + all 10 World 1 environments.
	var match_packed := load(PONG_MATCH_SCENE_PATH) as PackedScene
	if match_packed == null:
		push_error("Failed to load %s" % PONG_MATCH_SCENE_PATH)
		return false
	var match_node := match_packed.instantiate() as MatchController
	if match_node == null:
		push_error("Failed to instantiate PongMatch.")
		return false

	root.add_child(match_node)
	match_node.configure_quick_match()
	var arena := match_node.get_node_or_null("Arena") as Arena
	var renderer := match_node.get_theme_renderer()
	if arena == null or renderer == null:
		push_error("Missing Arena or WorldThemeRenderer in PongMatch.")
		root.remove_child(match_node)
		match_node.free()
		return false

	var baseline_rect := arena.get_playfield_rect()
	if renderer.visible or renderer.get_active_variant_key() != "none" or match_node.target_score != 5 or match_node.opponent_name != "TRAINING BOT":
		push_error("Quick Match isolation check failed on PongMatch scene.")
		root.remove_child(match_node)
		match_node.free()
		return false

	var seen_variants: Dictionary = {}
	for idx in range(world_1.levels.size()):
		var lvl := world_1.levels[idx]
		if not w1_theme.validate_environment_config(lvl.environment_id):
			push_error("Stage 4C environment validation failed for %s." % lvl.environment_id)
			root.remove_child(match_node)
			match_node.free()
			return false

		match_node.configure_campaign_level(world_1, lvl)
		if match_node.get_active_theme_id() != WorldThemeCatalog.WORLD_1_THEME_ID:
			push_error("Expected alien_spaceship active theme on %s." % lvl.level_id)
			root.remove_child(match_node)
			match_node.free()
			return false
		if match_node.get_active_environment_id() != lvl.environment_id or not renderer.visible:
			push_error("Theme renderer failed to activate environment %s." % lvl.environment_id)
			root.remove_child(match_node)
			match_node.free()
			return false
		var variant_key := renderer.get_active_variant_key()
		if variant_key == "none" or seen_variants.has(variant_key):
			push_error("Expected unique non-empty renderer variant for %s, got %s." % [lvl.level_id, variant_key])
			root.remove_child(match_node)
			match_node.free()
			return false
		seen_variants[variant_key] = true

		var light_prof := renderer.get_active_lighting_profile()
		var part_prof := renderer.get_active_particle_profile()
		var boss_prof := match_node.get_active_boss_profile()
		if not bool(light_prof.get("enabled", false)) or not bool(part_prof.get("enabled", false)):
			push_error("Expected lighting and particle profiles enabled on %s." % lvl.level_id)
			root.remove_child(match_node)
			match_node.free()
			return false
		if renderer.get_active_particle_count() <= 0 or renderer.get_active_decoration_count() <= 0:
			push_error("Expected active particles and decorations on %s." % lvl.level_id)
			root.remove_child(match_node)
			match_node.free()
			return false
		if idx < 9 and bool(boss_prof.get("enabled", false)):
			push_error("Non-boss level %s must not enable boss presentation." % lvl.level_id)
			root.remove_child(match_node)
			match_node.free()
			return false
		if idx == 9 and (not bool(boss_prof.get("enabled", false)) or str(boss_prof.get("title", "")) != "THE XENO OVERLORD"):
			push_error("Expected boss presentation profile active on w1_l10 / w1_alien_throne.")
			root.remove_child(match_node)
			match_node.free()
			return false

		if arena.get_playfield_rect() != baseline_rect:
			push_error("Theme application altered Arena playfield dimensions on %s." % lvl.level_id)
			root.remove_child(match_node)
			match_node.free()
			return false

	# Verify animation disable & reduced-effects mode preserve visibility and reduce overhead safely.
	var high_particles := renderer.get_active_particle_count()
	match_node.set_theme_animation_enabled(false)
	if not renderer.visible or renderer.is_animation_enabled() or renderer.is_processing():
		push_error("Disabling animation must keep environment visible while halting _process.")
		root.remove_child(match_node)
		match_node.free()
		return false
	match_node.set_theme_animation_enabled(true)
	if not renderer.is_processing():
		push_error("Re-enabling animation on animated World 1 level must restore _process.")
		root.remove_child(match_node)
		match_node.free()
		return false

	match_node.set_reduced_effects(true)
	var reduced_particles := renderer.get_active_particle_count()
	if not renderer.visible or not renderer.is_reduced_effects() or reduced_particles >= high_particles or renderer.is_processing():
		push_error("Reduced-effects mode must preserve environment visibility, lower particle count, and disable continuous redraws.")
		root.remove_child(match_node)
		match_node.free()
		return false
	match_node.set_reduced_effects(false)

	# Verify switching back to Quick Match resets particles, decorations, and boss presentation.
	match_node.configure_quick_match()
	if renderer.visible or renderer.get_active_particle_count() != 0 or renderer.get_active_decoration_count() != 0 or bool(match_node.get_active_boss_profile().get("enabled", false)):
		push_error("Returning from Campaign Boss to Quick Match leaked theme effects or boss presentation.")
		root.remove_child(match_node)
		match_node.free()
		return false

	root.remove_child(match_node)
	match_node.free()

	# Save-compatibility verification: pre-existing Stage 4A world_01 save continues loading cleanly.
	var legacy_payload := {
		"version": 1,
		"unlocked_world_ids": ["world_01"],
		"unlocked_level_ids": ["w1_l01", "w1_l02", "w1_l03"],
		"completed_level_ids": ["w1_l01", "w1_l02"],
		"best_scores": {
			"w1_l01": {"player_score": 5, "ai_score": 1},
			"w1_l02": {"player_score": 5, "ai_score": 3},
		},
		"last_world_id": "world_01",
		"last_level_id": "w1_l03",
	}
	var fw := FileAccess.open(TEST_COMPAT_SAVE_PATH, FileAccess.WRITE)
	if fw == null:
		push_error("Failed creating Stage 4A compatibility save test file.")
		return false
	fw.store_string(JSON.stringify(legacy_payload))
	fw.close()

	var compat_mgr := CampaignManager.new(TEST_COMPAT_SAVE_PATH)
	if not compat_mgr.is_level_completed("w1_l01") or not compat_mgr.is_level_completed("w1_l02") or not compat_mgr.is_level_unlocked("w1_l03"):
		push_error("Stage 4A world_01 save compatibility broke under Alien Spaceship World 1.")
		return false
	if compat_mgr.get_current_level_id() != "w1_l03":
		push_error("Stage 4A last_level_id did not preserve cleanly across World 1 theme update.")
		return false

	return true


func _test_stage_4d_objectives_and_ai() -> bool:
	_cleanup_save_files()
	var manager := CampaignManager.new(TEST_STAGE4D_SAVE_PATH)
	var world_1 := manager.get_world("world_01")
	if world_1 == null:
		push_error("Missing world_01 in Stage 4D verification.")
		return false

	# 1. Verify World 1 covers all 5 supported objective types + preserves Level 10 core balance & optional bonus.
	var seen_obj_types: Dictionary = {}
	for lvl in world_1.levels:
		var obj := lvl.get_objective_data()
		if obj == null or not obj.is_supported():
			push_error("Expected supported CampaignObjectiveData on %s." % lvl.level_id)
			return false
		seen_obj_types[int(obj.objective_type)] = true

	for req_type in [
		CampaignObjectiveData.ObjectiveType.STANDARD_VICTORY,
		CampaignObjectiveData.ObjectiveType.CLEAN_VICTORY,
		CampaignObjectiveData.ObjectiveType.TIMED_VICTORY,
		CampaignObjectiveData.ObjectiveType.COMEBACK_VICTORY,
		CampaignObjectiveData.ObjectiveType.PERFORMANCE_VICTORY,
	]:
		if not seen_obj_types.has(int(req_type)):
			push_error("World 1 must include objective type %d." % int(req_type))
			return false

	var l10 := manager.get_level("w1_l10")
	var l10_cfg := l10.get_gameplay_config()
	var l10_obj := l10.get_objective_data()
	if l10.target_score != 7 or not is_equal_approx(float(l10_cfg["ai_max_speed"]), 256.0) or not is_equal_approx(float(l10_cfg["ball_starting_speed"]), 256.0):
		push_error("Stage 4D must preserve Level 10 core target_score and AI/ball tuning.")
		return false
	if l10_obj == null or not l10_obj.has_bonus_challenge():
		push_error("Level 10 must carry optional bonus challenge metadata without blocking standard boss victory.")
		return false

	# 2. Evaluator unit checks for Clean, Timed, Comeback, Performance, and Level 10 Bonus.
	var ev := CampaignObjectiveEvaluator.new()

	# Clean Victory cap check (max AI 2)
	var clean_obj := manager.get_level("w1_l05").get_objective_data()
	ev.configure(clean_obj, 5)
	var clean_early := ev.on_score_changed(3, 3)
	if not bool(clean_early.get("mandatory_failed", false)):
		push_error("CLEAN_VICTORY must report mandatory failure when AI exceeds score cap.")
		return false
	ev.configure(clean_obj, 5)
	ev.on_score_changed(5, 2)
	var clean_ok := ev.evaluate_match_end(true, 5, 2)
	if not bool(clean_ok["level_cleared"]) or not bool(clean_ok["objective_completed"]):
		push_error("CLEAN_VICTORY should succeed at exact AI cap (5-2).")
		return false

	# Timed Victory pause vs active play tracking
	var timed_obj := manager.get_level("w1_l08").get_objective_data()
	ev.configure(timed_obj, 5)
	ev.step(30.0, false) # inactive/paused must NOT count
	if not is_equal_approx(ev.get_elapsed_play_seconds(), 0.0):
		push_error("Inactive or paused time must not advance Timed Victory timer.")
		return false
	var step_expire := ev.step(61.0, true)
	if not bool(step_expire.get("mandatory_failed", false)):
		push_error("TIMED_VICTORY must fail when active time exceeds limit.")
		return false

	# Comeback Victory threshold enforcement
	var comeback_obj := manager.get_level("w1_l04").get_objective_data()
	ev.configure(comeback_obj, 5)
	ev.on_score_changed(5, 1)
	var comeback_fail := ev.evaluate_match_end(true, 5, 1)
	if not bool(comeback_fail["match_won"]) or bool(comeback_fail["objective_completed"]) or bool(comeback_fail["level_cleared"]):
		push_error("COMEBACK_VICTORY win without AI reaching 2 pts must not clear the level.")
		return false
	ev.configure(comeback_obj, 5)
	ev.on_score_changed(0, 2)
	ev.on_score_changed(5, 2)
	var comeback_ok := ev.evaluate_match_end(true, 5, 2)
	if not bool(comeback_ok["level_cleared"]):
		push_error("COMEBACK_VICTORY should clear when AI reached 2 pts before player won.")
		return false

	# Performance Victory combined margin + time
	var perf_obj := manager.get_level("w1_l09").get_objective_data()
	ev.configure(perf_obj, 5)
	ev.step(25.0, true)
	var perf_fail := ev.evaluate_match_end(true, 5, 4) # +1 margin < +2
	if bool(perf_fail["level_cleared"]):
		push_error("PERFORMANCE_VICTORY must fail when margin is below required +2.")
		return false
	ev.configure(perf_obj, 5)
	ev.step(25.0, true)
	var perf_ok := ev.evaluate_match_end(true, 5, 3) # +2 margin within 65s
	if not bool(perf_ok["level_cleared"]):
		push_error("PERFORMANCE_VICTORY should succeed when margin and time requirements are met.")
		return false

	# 3. End-to-end MatchController + Main integration for failed objective vs cleared + Level 10 optional bonus mastery.
	var main_packed := load(MAIN_SCENE_PATH) as PackedScene
	var main_node := main_packed.instantiate()
	root.add_child(main_node)
	var nav_mgr: CampaignManager = main_node.configure_campaign_save_path(TEST_STAGE4D_SAVE_PATH)

	# Complete w1_l01..w1_l03 quickly so w1_l04 is unlocked.
	for n in range(1, 4):
		nav_mgr.record_level_completion(CampaignCatalog.format_level_id(1, n), 5, 0)

	if not main_node.show_campaign_match("w1_l04"):
		push_error("Failed launching unlocked w1_l04.")
		root.remove_child(main_node)
		main_node.free()
		return false

	var l4_match := main_node.get_active_screen() as MatchController
	var hud := l4_match.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var obj_label := hud.get_node_or_null("%ObjectiveHudLabel") as Label
	var res_obj_label := hud.get_node_or_null("%ResultObjectiveLabel") as Label
	if obj_label == null or not obj_label.visible or res_obj_label == null:
		push_error("Expected %ObjectiveHudLabel visible during campaign match.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Sweep 5-0 on COMEBACK_VICTORY -> must fail objective and NOT unlock w1_l05.
	for _p in range(5):
		if l4_match.state != MatchControllerScript.MatchState.PLAYING:
			l4_match.step_match(l4_match.point_pause_seconds + 0.1)
			l4_match.step_match(l4_match.serve_countdown_seconds + 0.1)
		l4_match.score_point(true)

	if nav_mgr.is_level_completed("w1_l04") or nav_mgr.is_level_unlocked("w1_l05"):
		push_error("Failing w1_l04 comeback objective must not mark complete or unlock w1_l05.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if not res_obj_label.visible or not res_obj_label.text.contains("OBJECTIVE FAILED"):
		push_error("Expected ResultObjectiveLabel to explain objective failure on w1_l04.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Restart w1_l04, let AI score 2, then win 5-2 -> clears w1_l04 and unlocks w1_l05.
	l4_match.start_new_match()
	for _a in range(2):
		if l4_match.state != MatchControllerScript.MatchState.PLAYING:
			l4_match.step_match(l4_match.point_pause_seconds + 0.1)
			l4_match.step_match(l4_match.serve_countdown_seconds + 0.1)
		l4_match.score_point(false)
	for _p in range(5):
		if l4_match.state != MatchControllerScript.MatchState.PLAYING:
			l4_match.step_match(l4_match.point_pause_seconds + 0.1)
			l4_match.step_match(l4_match.serve_countdown_seconds + 0.1)
		l4_match.score_point(true)

	if not nav_mgr.is_level_completed("w1_l04") or not nav_mgr.is_level_unlocked("w1_l05"):
		push_error("Expected w1_l04 comeback victory 5-2 to clear w1_l04 and unlock w1_l05.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Complete w1_l05..w1_l09, then test w1_l10 7-6 clear (no bonus) + 7-5 bonus mastery + replay retention.
	for n in range(5, 10):
		nav_mgr.record_level_completion(CampaignCatalog.format_level_id(1, n), 5, 0)

	l4_match.exit_to_menu_requested.emit()
	(main_node.get_active_screen() as LevelSelect).back_to_worlds_requested.emit()
	(main_node.get_active_screen() as WorldSelect).back_to_menu_requested.emit()

	if not main_node.show_campaign_match("w1_l10"):
		push_error("Expected unlocked w1_l10 boss level to launch.")
		root.remove_child(main_node)
		main_node.free()
		return false
	var l10_match := main_node.get_active_screen() as MatchController
	for _a in range(6):
		if l10_match.state != MatchControllerScript.MatchState.PLAYING:
			l10_match.step_match(l10_match.point_pause_seconds + 0.1)
			l10_match.step_match(l10_match.serve_countdown_seconds + 0.1)
		l10_match.score_point(false)
	for _p in range(7):
		if l10_match.state != MatchControllerScript.MatchState.PLAYING:
			l10_match.step_match(l10_match.point_pause_seconds + 0.1)
			l10_match.step_match(l10_match.serve_countdown_seconds + 0.1)
		l10_match.score_point(true)

	if not nav_mgr.is_level_completed("w1_l10") or not nav_mgr.is_world_unlocked("world_02") or nav_mgr.has_bonus_completed("w1_l10"):
		push_error("Beating Level 10 7-6 must clear w1_l10 and unlock world_02 without requiring optional bonus.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Replay 7-5 earns optional bonus mastery, and later 7-6 replay preserves mastery.
	l10_match.start_new_match()
	for _a in range(5):
		if l10_match.state != MatchControllerScript.MatchState.PLAYING:
			l10_match.step_match(l10_match.point_pause_seconds + 0.1)
			l10_match.step_match(l10_match.serve_countdown_seconds + 0.1)
		l10_match.score_point(false)
	for _p in range(7):
		if l10_match.state != MatchControllerScript.MatchState.PLAYING:
			l10_match.step_match(l10_match.point_pause_seconds + 0.1)
			l10_match.step_match(l10_match.serve_countdown_seconds + 0.1)
		l10_match.score_point(true)
	if not nav_mgr.has_bonus_completed("w1_l10"):
		push_error("Beating Level 10 7-5 must record optional bonus mastery.")
		root.remove_child(main_node)
		main_node.free()
		return false
	nav_mgr.record_level_completion("w1_l10", 7, 6, {"level_cleared": true, "bonus_completed": false})
	if not nav_mgr.has_bonus_completed("w1_l10"):
		push_error("Replaying Level 10 without bonus must not erase prior bonus mastery.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Quick Match isolation check after Campaign match
	l10_match.exit_to_menu_requested.emit()
	(main_node.get_active_screen() as LevelSelect).back_to_worlds_requested.emit()
	(main_node.get_active_screen() as WorldSelect).back_to_menu_requested.emit()
	main_node.show_quick_match()
	var qm := main_node.get_active_screen() as MatchController
	var qm_hud := qm.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var qm_obj_lbl := qm_hud.get_node_or_null("%ObjectiveHudLabel") as Label
	if qm.get_objective_evaluator().is_configured() or (qm_obj_lbl != null and qm_obj_lbl.visible):
		push_error("Quick Match must keep CampaignObjectiveEvaluator inactive and objective HUD hidden.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# AI Stage 4D parameters keep paddle clamped inside arena bounds
	var qm_ai := qm.get_node_or_null("AIPaddle") as AIPaddle
	var qm_arena := qm.get_node_or_null("Arena") as Arena
	qm_ai.reaction_delay = 0.12
	qm_ai.prediction_accuracy = 0.65
	qm_ai.mistake_probability = 0.25
	qm_ai.set_active(true)
	qm_ai.update_ball_observation(Vector2(200.0, 999.0), Vector2(220.0, 140.0))
	for _step in range(10):
		qm_ai.step_ai(0.05)
	if qm_ai.global_position.y < qm_arena.get_top_y() or qm_ai.global_position.y > qm_arena.get_bottom_y():
		push_error("AI paddle left arena vertical bounds with Stage 4D difficulty tuning.")
		root.remove_child(main_node)
		main_node.free()
		return false

	root.remove_child(main_node)
	main_node.free()
	return true


func _test_stage_4e_powerup_campaign_isolation() -> bool:
	_cleanup_save_files()
	var manager := CampaignManager.new(TEST_STAGE4D_SAVE_PATH)
	var world_1 := manager.get_world("world_01")
	if world_1 == null:
		push_error("Missing world_01 in Stage 4E verification.")
		return false

	var enabled_count := 0
	for lvl in world_1.levels:
		var pu_cfg := lvl.get_powerup_config()
		if bool(pu_cfg.get("enabled", false)):
			enabled_count += 1
	if enabled_count == 0 or enabled_count == world_1.levels.size():
		push_error("Stage 4E power-ups must be selectively varied across World 1 levels (got %d enabled)." % enabled_count)
		return false

	var l1 := manager.get_level("w1_l01")
	var l10 := manager.get_level("w1_l10")
	if l1.is_powerups_enabled() or l10.is_powerups_enabled():
		push_error("w1_l01 and w1_l10 (Boss) must keep power-ups disabled by default.")
		return false

	var match_packed := load(PONG_MATCH_SCENE_PATH) as PackedScene
	var match_node := match_packed.instantiate() as MatchController
	root.add_child(match_node)
	match_node.configure_quick_match()
	var pu_mgr := match_node.get_power_up_manager()
	if pu_mgr == null or pu_mgr.is_enabled():
		push_error("Quick Match must keep PowerUpManager disabled.")
		root.remove_child(match_node)
		match_node.free()
		return false

	var l3 := manager.get_level("w1_l03")
	match_node.configure_campaign_level(world_1, l3)
	if not pu_mgr.is_enabled():
		push_error("Expected w1_l03 campaign match to activate PowerUpManager.")
		root.remove_child(match_node)
		match_node.free()
		return false

	match_node.configure_campaign_level(world_1, l10)
	if pu_mgr.is_enabled():
		push_error("Level 10 boss match must keep PowerUpManager disabled by default.")
		root.remove_child(match_node)
		match_node.free()
		return false

	root.remove_child(match_node)
	match_node.free()
	return true


func _test_stage_4f1_boss_compatibility() -> bool:
	_cleanup_save_files()
	var manager := CampaignManager.new(TEST_STAGE4D_SAVE_PATH)
	var world_1 := manager.get_world("world_01")
	var l1 := manager.get_level("w1_l01")
	var l10 := manager.get_level("w1_l10")
	if world_1 == null or l1 == null or l10 == null:
		return false
	if l1.has_boss() or not l10.has_boss() or l10.boss_id != "xeno_orb":
		push_error("Expected only w1_l10 to carry boss_id == 'xeno_orb' in World 1.")
		return false

	var match_packed := load(PONG_MATCH_SCENE_PATH) as PackedScene
	var match_node := match_packed.instantiate() as MatchController
	root.add_child(match_node)

	match_node.configure_quick_match()
	var boss_mgr := match_node.get_boss_manager()
	if boss_mgr == null or boss_mgr.is_enabled():
		push_error("Quick Match must keep BossManager disabled.")
		root.remove_child(match_node)
		match_node.free()
		return false

	match_node.configure_campaign_level(world_1, l10)
	if not boss_mgr.is_enabled() or boss_mgr.get_boss_data() == null or boss_mgr.get_boss_data().boss_id != "xeno_orb":
		push_error("Expected w1_l10 to enable BossManager with XENO-ORB.")
		root.remove_child(match_node)
		match_node.free()
		return false

	match_node.configure_quick_match()
	if boss_mgr.is_enabled():
		push_error("Switching from XENO-ORB back to Quick Match must disable BossManager.")
		root.remove_child(match_node)
		match_node.free()
		return false

	root.remove_child(match_node)
	match_node.free()
	return true


