extends SceneTree
## Focused headless verification suite for Stage 4F-5A, 4F-5B, 4F-5C, 4F-5D & 4F-5E:
## World 2: THE POWER PLANT — Playable Foundation, 10 Power Plant theme profiles,
## honest planned-level gating (2-6..2-10), Level 2-1 (COLD START) Rally Acceleration,
## Level 2-2 (LIVE WIRE) Clean Victory + Power-Ups, Level 2-3 (POWER SURGE)
## Timed Victory + Power Grid Surge cycle, Level 2-4 (CONDUIT BREAK)
## Arc Discharge deflection hazard, and Level 2-5 (STATIC CLING) Magnetic Field hazard.
## Run with: godot --headless --path . --script res://tests/test_world_2.gd

const MAIN_SCENE_PATH := "res://scenes/main/main.tscn"
const PONG_MATCH_SCENE_PATH := "res://scenes/game/pong_match.tscn"
const TEST_SAVE_PATH := "user://test_world2_stage4f5.json"
const TEST_COMPAT_SAVE_PATH := "user://test_world2_compat.json"
const MatchControllerScript := preload("res://scripts/game/match_controller.gd")


func _initialize() -> void:
	_run_all_tests.call_deferred()


func _run_all_tests() -> void:
	_cleanup_save_files()
	var passed := (
		_test_world2_catalog_and_planned_levels()
		and _test_world2_unlock_save_compat_and_ui_gating()
		and _test_world2_ten_theme_profiles_and_reduced_effects()
		and _test_level_2_1_rally_accel_ramp_cap_and_reset()
		and _test_rally_accel_pause_restart_end_composition_and_isolation()
		and _test_level_2_2_live_wire_gameplay_powerups_and_objective()
		and _test_level_2_3_power_surge_cycle_pause_cleanup_and_compat()
		and _test_level_2_4_conduit_break_arc_discharge_and_compat()
		and _test_level_2_5_static_cling_magnetic_field_and_compat()
	)
	_cleanup_save_files()
	if passed:
		print("All Stage 4F-5A..4F-5E World 2 Power Plant, Cold Start, Live Wire, Power Surge, Conduit Break & Static Cling tests passed.")
	quit(0 if passed else 1)


func _cleanup_save_files() -> void:
	for base_path in [TEST_SAVE_PATH, TEST_COMPAT_SAVE_PATH]:
		for path in [base_path, "%s.bak" % base_path, "%s.tmp" % base_path]:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _advance_to_playing(match_node: MatchController) -> void:
	if match_node.state == MatchControllerScript.MatchState.POINT_SCORED:
		match_node.step_match(match_node.point_pause_seconds + 0.05)
	if match_node.state == MatchControllerScript.MatchState.READY_SERVE:
		match_node.step_match(match_node.serve_countdown_seconds + 0.05)


func _test_world2_catalog_and_planned_levels() -> bool:
	var manager := CampaignManager.new(TEST_SAVE_PATH)
	var world_2 := manager.get_world("world_02")
	if world_2 == null:
		push_error("Missing world_02 in CampaignManager.")
		return false
	if world_2.world_name != "The Power Plant" or world_2.theme_id != WorldThemeCatalog.WORLD_2_THEME_ID or world_2.is_placeholder:
		push_error("Expected world_02 to be registered as active 'The Power Plant' with theme_id 'the_power_plant'.")
		return false
	if world_2.required_world_id != "world_01" or world_2.required_level_id != "w1_l10":
		push_error("World 2 must preserve w1_l10 unlock requirement.")
		return false

	var expected_names: Array[String] = [
		"COLD START",
		"LIVE WIRE",
		"POWER SURGE",
		"CONDUIT BREAK",
		"STATIC CLING",
		"OVERLOAD",
		"BROWNOUT",
		"ARC JUMP",
		"GRID FAILURE",
		"VOLTBERUS — BOSS",
	]
	if world_2.levels.size() != expected_names.size():
		push_error("Expected 10 levels in world_02, got %d." % world_2.levels.size())
		return false

	for idx in range(world_2.levels.size()):
		var lvl := world_2.levels[idx]
		if lvl.level_name != expected_names[idx]:
			push_error("Expected World 2 level %d name '%s', got '%s'." % [idx + 1, expected_names[idx], lvl.level_name])
			return false
		if lvl.environment_id != WorldThemeCatalog.WORLD_2_ENVIRONMENT_IDS[idx]:
			push_error("Expected World 2 level %d environment '%s', got '%s'." % [idx + 1, WorldThemeCatalog.WORLD_2_ENVIRONMENT_IDS[idx], lvl.environment_id])
			return false
		if idx == 0:
			if lvl.is_placeholder or not lvl.has_rally_acceleration() or lvl.is_powerups_enabled() or lvl.has_environment_mechanic():
				push_error("Level 2-1 (COLD START) must be playable, enable rally acceleration, and keep power-ups/hazards off.")
				return false
		elif idx == 1:
			if lvl.is_placeholder or lvl.has_rally_acceleration() or not lvl.is_powerups_enabled() or lvl.has_environment_mechanic():
				push_error("Level 2-2 (LIVE WIRE) must be playable, enable power-ups, and leave rally acceleration/hazards off.")
				return false
			if lvl.get_opponent_name() != "WIRE SENTRY" or lvl.target_score != 5 or lvl.difficulty != 5:
				push_error("Level 2-2 (LIVE WIRE) identity/target_score mismatch.")
				return false
			var l2_obj := lvl.get_objective_data()
			if l2_obj == null or l2_obj.objective_type != CampaignObjectiveData.ObjectiveType.CLEAN_VICTORY or l2_obj.max_opponent_score != 3:
				push_error("Level 2-2 (LIVE WIRE) must use CLEAN VICTORY with max_opponent_score == 3.")
				return false
			var l2_pu := lvl.get_powerup_config()
			var expected_pool := ["speed_boost", "energy_ball", "energy_shield", "paddle_boost"]
			var actual_pool: Array = l2_pu.get("allowed_types", [])
			if not is_equal_approx(float(l2_pu["spawn_probability"]), 0.42) or not is_equal_approx(float(l2_pu["spawn_cooldown"]), 8.0) or int(l2_pu["max_simultaneous_pickups"]) != 1:
				push_error("Level 2-2 power-up timing/cap mismatch: %s" % str(l2_pu))
				return false
			if actual_pool.size() != expected_pool.size():
				push_error("Level 2-2 allowed_types count mismatch: %s" % str(actual_pool))
				return false
			for req_id in expected_pool:
				if not actual_pool.has(req_id):
					push_error("Level 2-2 missing required power-up '%s'." % req_id)
					return false
		elif idx == 2:
			if lvl.is_placeholder or lvl.has_rally_acceleration() or lvl.is_powerups_enabled() or not lvl.has_environment_mechanic():
				push_error("Level 2-3 (POWER SURGE) must be playable, enable environment mechanic, and leave rally acceleration/power-ups off.")
				return false
			if lvl.get_opponent_name() != "SURGE REGULATOR" or lvl.target_score != 5 or lvl.difficulty != 5:
				push_error("Level 2-3 (POWER SURGE) identity/target_score mismatch.")
				return false
			var l3_gp := lvl.get_gameplay_config()
			if (
				not is_equal_approx(float(l3_gp["ai_max_speed"]), 214.0)
				or not is_equal_approx(float(l3_gp["ai_reaction_smoothing"]), 9.4)
				or not is_equal_approx(float(l3_gp["ai_dead_zone"]), 9.0)
				or not is_equal_approx(float(l3_gp["ai_reaction_delay"]), 0.05)
				or not is_equal_approx(float(l3_gp["ai_prediction_accuracy"]), 0.36)
				or not is_equal_approx(float(l3_gp["ai_mistake_probability"]), 0.05)
				or not is_equal_approx(float(l3_gp["ball_starting_speed"]), 220.0)
				or not is_equal_approx(float(l3_gp["ball_speed_increment"]), 11.0)
			):
				push_error("Level 2-3 (POWER SURGE) gameplay tuning mismatch: %s" % str(l3_gp))
				return false
			var l3_obj := lvl.get_objective_data()
			if l3_obj == null or l3_obj.objective_type != CampaignObjectiveData.ObjectiveType.TIMED_VICTORY or not is_equal_approx(l3_obj.time_limit_seconds, 70.0):
				push_error("Level 2-3 (POWER SURGE) must use TIMED VICTORY with 70s limit.")
				return false
			var l3_env := lvl.get_environment_mechanic_config()
			if (
				str(l3_env["hazard_type"]) != "power_grid_surge"
				or not is_equal_approx(float(l3_env["initial_delay"]), 8.0)
				or not is_equal_approx(float(l3_env["warning_duration"]), 1.5)
				or not is_equal_approx(float(l3_env["surge_duration"]), 2.5)
				or not is_equal_approx(float(l3_env["recovery_duration"]), 7.0)
				or not is_equal_approx(float(l3_env["ball_speed_multiplier"]), 1.15)
			):
				push_error("Level 2-3 power_grid_surge config mismatch: %s" % str(l3_env))
				return false
		elif idx == 3:
			if lvl.is_placeholder or lvl.has_rally_acceleration() or lvl.is_powerups_enabled() or not lvl.has_environment_mechanic():
				push_error("Level 2-4 (CONDUIT BREAK) must be playable, enable environment mechanic, and leave rally acceleration/power-ups off.")
				return false
			if lvl.get_opponent_name() != "ARC BREAKER" or lvl.target_score != 5 or lvl.difficulty != 6:
				push_error("Level 2-4 (CONDUIT BREAK) identity/target_score/difficulty mismatch.")
				return false
			var l4_gp := lvl.get_gameplay_config()
			if (
				not is_equal_approx(float(l4_gp["ai_max_speed"]), 220.0)
				or not is_equal_approx(float(l4_gp["ai_reaction_smoothing"]), 9.8)
				or not is_equal_approx(float(l4_gp["ai_dead_zone"]), 8.5)
				or not is_equal_approx(float(l4_gp["ai_reaction_delay"]), 0.04)
				or not is_equal_approx(float(l4_gp["ai_prediction_accuracy"]), 0.40)
				or not is_equal_approx(float(l4_gp["ai_mistake_probability"]), 0.05)
				or not is_equal_approx(float(l4_gp["ball_starting_speed"]), 226.0)
				or not is_equal_approx(float(l4_gp["ball_speed_increment"]), 12.0)
			):
				push_error("Level 2-4 (CONDUIT BREAK) gameplay tuning mismatch: %s" % str(l4_gp))
				return false
			var l4_obj := lvl.get_objective_data()
			if l4_obj == null or l4_obj.objective_type != CampaignObjectiveData.ObjectiveType.STANDARD_VICTORY:
				push_error("Level 2-4 (CONDUIT BREAK) must use STANDARD VICTORY.")
				return false
			var l4_env := lvl.get_environment_mechanic_config()
			if (
				str(l4_env["hazard_type"]) != "arc_discharge"
				or not is_equal_approx(float(l4_env["initial_delay"]), 9.0)
				or not is_equal_approx(float(l4_env["warning_duration"]), 1.5)
				or not is_equal_approx(float(l4_env["active_duration"]), 2.0)
				or not is_equal_approx(float(l4_env["recovery_duration"]), 7.0)
				or not is_equal_approx(float(l4_env["ball_speed_multiplier"]), 1.0)
				or l4_env.get("zone_size", Vector2.ZERO) != Vector2(88.0, 116.0)
				or not is_equal_approx(float(l4_env["deflection_base_deg"]), 24.0)
				or not is_equal_approx(float(l4_env["deflection_offset_deg"]), 10.0)
				or not is_equal_approx(float(l4_env["max_deflection_angle_deg"]), 50.0)
			):
				push_error("Level 2-4 arc_discharge config mismatch: %s" % str(l4_env))
				return false
		elif idx == 4:
			if lvl.is_placeholder or lvl.has_rally_acceleration() or lvl.is_powerups_enabled() or not lvl.has_environment_mechanic():
				push_error("Level 2-5 (STATIC CLING) must be playable, enable environment mechanic, and leave rally acceleration/power-ups off.")
				return false
			if lvl.get_opponent_name() != "MAGNETRON" or lvl.target_score != 5 or lvl.difficulty != 6:
				push_error("Level 2-5 (STATIC CLING) identity/target_score/difficulty mismatch.")
				return false
			var l5_gp := lvl.get_gameplay_config()
			if (
				not is_equal_approx(float(l5_gp["ai_max_speed"]), 226.0)
				or not is_equal_approx(float(l5_gp["ai_reaction_smoothing"]), 10.2)
				or not is_equal_approx(float(l5_gp["ai_dead_zone"]), 8.0)
				or not is_equal_approx(float(l5_gp["ai_reaction_delay"]), 0.04)
				or not is_equal_approx(float(l5_gp["ai_prediction_accuracy"]), 0.44)
				or not is_equal_approx(float(l5_gp["ai_mistake_probability"]), 0.04)
				or not is_equal_approx(float(l5_gp["ball_starting_speed"]), 230.0)
				or not is_equal_approx(float(l5_gp["ball_speed_increment"]), 12.5)
			):
				push_error("Level 2-5 (STATIC CLING) gameplay tuning mismatch: %s" % str(l5_gp))
				return false
			var l5_obj := lvl.get_objective_data()
			if l5_obj == null or l5_obj.objective_type != CampaignObjectiveData.ObjectiveType.STANDARD_VICTORY:
				push_error("Level 2-5 (STATIC CLING) must use STANDARD VICTORY.")
				return false
			var l5_env := lvl.get_environment_mechanic_config()
			if (
				str(l5_env["hazard_type"]) != "magnetic_field"
				or not is_equal_approx(float(l5_env["initial_delay"]), 8.0)
				or not is_equal_approx(float(l5_env["warning_duration"]), 1.5)
				or not is_equal_approx(float(l5_env["active_duration"]), 3.0)
				or not is_equal_approx(float(l5_env["recovery_duration"]), 6.5)
				or not is_equal_approx(float(l5_env["ball_speed_multiplier"]), 1.0)
				or l5_env.get("zone_size", Vector2.ZERO) != Vector2(144.0, 144.0)
				or not is_equal_approx(float(l5_env["magnetic_field_radius"]), 72.0)
				or not is_equal_approx(float(l5_env["max_magnetic_deviation_deg"]), 18.0)
			):
				push_error("Level 2-5 magnetic_field config mismatch: %s" % str(l5_env))
				return false
		else:
			if not lvl.is_placeholder:
				push_error("Planned World 2 level %s must remain is_placeholder == true in Stage 4F-5E." % lvl.level_id)
				return false

	var l10 := manager.get_level("w2_l10")
	if l10 == null or l10.boss_id != "voltberus" or l10.target_score != 7:
		push_error("Expected w2_l10 to preserve VOLTBERUS boss_id and target_score 7.")
		return false

	var volt := BossCatalog.get_boss("voltberus")
	if volt == null or volt.display_name != "VOLTBERUS" or volt.subtitle != "THREE-HEADED ELECTRIC GUARDIAN":
		push_error("BossCatalog VOLTBERUS identity must remain intact.")
		return false

	return true


func _test_world2_unlock_save_compat_and_ui_gating() -> bool:
	_cleanup_save_files()
	# 1. Verify legacy v1 save mid-World 1 loads without breaking or prematurely unlocking World 2.
	var legacy_payload := {
		"version": CampaignSaveStore.SAVE_VERSION,
		"unlocked_world_ids": ["world_01"],
		"unlocked_level_ids": ["w1_l01", "w1_l02"],
		"completed_level_ids": ["w1_l01"],
		"best_scores": {"w1_l01": {"player_score": 5, "ai_score": 1}},
		"last_world_id": "world_01",
		"last_level_id": "w1_l02",
	}
	var fw := FileAccess.open(TEST_COMPAT_SAVE_PATH, FileAccess.WRITE)
	if fw == null:
		push_error("Failed writing World 2 legacy save test file.")
		return false
	fw.store_string(JSON.stringify(legacy_payload))
	fw.close()

	var compat_mgr := CampaignManager.new(TEST_COMPAT_SAVE_PATH)
	if compat_mgr.is_world_unlocked("world_02") or not compat_mgr.is_level_completed("w1_l01") or not compat_mgr.is_level_unlocked("w1_l02"):
		push_error("World 2 must stay locked for mid-World 1 save files and preserve World 1 progress.")
		return false

	# Completing w1_l02..w1_l10 unlocks World 2 and w2_l01 naturally.
	for num in range(2, 11):
		compat_mgr.record_level_completion(CampaignCatalog.format_level_id(1, num), 7 if num == 10 else 5, 3)

	if not compat_mgr.is_world_unlocked("world_02") or not compat_mgr.is_level_unlocked("w2_l01"):
		push_error("Completing w1_l10 must unlock world_02 and w2_l01.")
		return false

	# 2. Verify Main / WorldSelect / LevelSelect flow into World 2, PLANNED gating (2-3..2-10), and 2-1 -> 2-2 progression.
	var main_packed := load(MAIN_SCENE_PATH) as PackedScene
	if main_packed == null:
		push_error("Failed loading Main scene.")
		return false
	var main_node := main_packed.instantiate()
	root.add_child(main_node)
	var nav_mgr: CampaignManager = main_node.configure_campaign_save_path(TEST_COMPAT_SAVE_PATH)

	# Locked w2_l02..w2_l05 (before clearing prerequisites) and planned w2_l06..w2_l10 must not be launchable.
	if main_node.show_campaign_match("w2_l02") or main_node.show_campaign_match("w2_l03") or main_node.show_campaign_match("w2_l04") or main_node.show_campaign_match("w2_l05") or main_node.show_campaign_match("w2_l06") or main_node.show_campaign_match("w2_l10"):
		push_error("Locked w2_l02..w2_l05 and planned w2_l06..w2_l10 must not be launchable through Main.show_campaign_match().")
		root.remove_child(main_node)
		main_node.free()
		return false

	(main_node.get_active_screen() as MainMenu).trigger_campaign()
	var world_select := main_node.get_active_screen() as WorldSelect
	var w2_btn := world_select.get_world_button("world_02")
	if w2_btn == null or w2_btn.disabled or not w2_btn.text.contains("THE POWER PLANT"):
		push_error("Unlocked World 2 button should display THE POWER PLANT and be enabled.")
		root.remove_child(main_node)
		main_node.free()
		return false

	if not world_select.select_world_by_id("world_02"):
		push_error("Expected unlocked World 2 to open LevelSelect.")
		root.remove_child(main_node)
		main_node.free()
		return false

	var level_select := main_node.get_active_screen() as LevelSelect
	var l1_btn := level_select.get_level_button("w2_l01")
	var l2_btn := level_select.get_level_button("w2_l02")
	var l3_btn := level_select.get_level_button("w2_l03")
	var l4_btn := level_select.get_level_button("w2_l04")
	var l5_btn := level_select.get_level_button("w2_l05")
	var l6_btn := level_select.get_level_button("w2_l06")
	var l10_btn := level_select.get_level_button("w2_l10")
	if l1_btn == null or l1_btn.disabled or not l1_btn.text.contains("COLD START"):
		push_error("Expected w2_l01 (COLD START) button enabled in World 2 LevelSelect.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if l2_btn == null or not l2_btn.disabled or not l2_btn.text.contains("[LOCKED]"):
		push_error("Expected w2_l02 button disabled and marked [LOCKED] before clearing 2-1.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if l3_btn == null or not l3_btn.disabled or not l3_btn.text.contains("[LOCKED]"):
		push_error("Expected playable w2_l03 button disabled and marked [LOCKED] before clearing 2-2.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if l4_btn == null or not l4_btn.disabled or not l4_btn.text.contains("[LOCKED]"):
		push_error("Expected playable w2_l04 button disabled and marked [LOCKED] before clearing 2-3.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if l5_btn == null or not l5_btn.disabled or not l5_btn.text.contains("[LOCKED]"):
		push_error("Expected playable w2_l05 button disabled and marked [LOCKED] before clearing 2-4.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if l6_btn == null or not l6_btn.disabled or not l6_btn.text.contains("[PLANNED]"):
		push_error("Expected w2_l06 button disabled and marked [PLANNED].")
		root.remove_child(main_node)
		main_node.free()
		return false
	if l10_btn == null or not l10_btn.disabled or not l10_btn.text.contains("[PLANNED]"):
		push_error("Expected w2_l10 button disabled and marked [PLANNED].")
		root.remove_child(main_node)
		main_node.free()
		return false
	if level_select.select_level_slot("w2_l02") or level_select.select_level_slot("w2_l03") or level_select.select_level_slot("w2_l04") or level_select.select_level_slot("w2_l05") or level_select.select_level_slot("w2_l06"):
		push_error("Locked w2_l02..w2_l05 and planned w2_l06 must not be selectable in LevelSelect before prerequisites are cleared.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Launch Level 2-1 (COLD START)
	if not level_select.play_selected_level():
		push_error("Expected w2_l01 to launch from LevelSelect.")
		root.remove_child(main_node)
		main_node.free()
		return false
	var w2_match := main_node.get_active_screen() as MatchController
	if w2_match == null or w2_match.campaign_level_id != "w2_l01" or w2_match.get_active_theme_id() != WorldThemeCatalog.WORLD_2_THEME_ID:
		push_error("Expected PongMatch configured for w2_l01 with 'the_power_plant' theme.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Winning w2_l01 clears it and unlocks w2_l02 (LIVE WIRE).
	for _p in range(w2_match.target_score):
		_advance_to_playing(w2_match)
		w2_match.score_point(true)
	if not nav_mgr.is_level_completed("w2_l01") or not nav_mgr.is_level_unlocked("w2_l02"):
		push_error("Winning w2_l01 must record completion and unlock w2_l02 in CampaignManager.")
		root.remove_child(main_node)
		main_node.free()
		return false
	var hud := w2_match.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var res_obj := hud.get_node_or_null("%ResultObjectiveLabel") as Label if hud != null else null
	if res_obj == null or not res_obj.text.contains("UNLOCKED: W2-L02"):
		push_error("Expected MatchHUD completion result after w2_l01 to show UNLOCKED: W2-L02, got '%s'." % (res_obj.text if res_obj != null else "<null>"))
		root.remove_child(main_node)
		main_node.free()
		return false

	# Return to LevelSelect -> w2_l01 replayable, w2_l02 unlocked & selectable, w2_l03/w2_l04 locked, w2_l05 [PLANNED].
	w2_match.exit_to_menu_requested.emit()
	level_select = main_node.get_active_screen() as LevelSelect
	if level_select.get_level_button("w2_l01").disabled or level_select.get_level_button("w2_l02").disabled or not level_select.get_level_button("w2_l03").disabled or not level_select.get_level_button("w2_l04").disabled or not level_select.get_level_button("w2_l05").disabled:
		push_error("After clearing 2-1, w2_l01 and w2_l02 must be enabled while locked w2_l03/w2_l04 and planned w2_l05 stay disabled.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if not level_select.select_level_slot("w2_l02") or level_select.select_level_slot("w2_l03") or level_select.select_level_slot("w2_l04") or level_select.select_level_slot("w2_l05"):
		push_error("Expected w2_l02 selectable and locked w2_l03/w2_l04 / planned w2_l05 unselectable after clearing 2-1.")
		root.remove_child(main_node)
		main_node.free()
		return false

	var sel_opp := level_select.get_node_or_null("%SelectedOpponentLabel") as Label
	var sel_obj := level_select.get_node_or_null("%SelectedObjectiveLabel") as Label
	if sel_opp == null or not sel_opp.text.contains("WIRE SENTRY") or sel_obj == null or not sel_obj.text.contains("CLEAN VICTORY") or not sel_obj.text.contains("POWER-UPS ACTIVE"):
		push_error("LevelSelect details for w2_l02 did not present WIRE SENTRY, CLEAN VICTORY, and POWER-UPS ACTIVE.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Launch Level 2-2 (LIVE WIRE)
	if not level_select.play_selected_level():
		push_error("Expected unlocked w2_l02 (LIVE WIRE) to launch from LevelSelect.")
		root.remove_child(main_node)
		main_node.free()
		return false
	var l2_match := main_node.get_active_screen() as MatchController
	if l2_match == null or l2_match.campaign_level_id != "w2_l02" or l2_match.opponent_name != "WIRE SENTRY" or l2_match.get_active_environment_id() != "w2_live_wire":
		push_error("Expected PongMatch configured for w2_l02 (WIRE SENTRY / w2_live_wire).")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Winning 5-4 fails Clean Victory (max AI 3) -> must NOT complete w2_l02.
	for _a in range(4):
		_advance_to_playing(l2_match)
		l2_match.score_point(false)
	for _p in range(5):
		_advance_to_playing(l2_match)
		l2_match.score_point(true)
	if nav_mgr.is_level_completed("w2_l02"):
		push_error("Winning w2_l02 5-4 must fail Clean Victory (AI <= 3) and not mark level complete.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Restart and win 5-3 -> clears w2_l02 cleanly and unlocks playable w2_l03 (POWER SURGE).
	l2_match.start_new_match()
	for _a in range(3):
		_advance_to_playing(l2_match)
		l2_match.score_point(false)
	for _p in range(5):
		_advance_to_playing(l2_match)
		l2_match.score_point(true)
	if not nav_mgr.is_level_completed("w2_l02") or not nav_mgr.is_level_unlocked("w2_l03"):
		push_error("Winning w2_l02 5-3 must satisfy Clean Victory (AI <= 3) and unlock w2_l03.")
		root.remove_child(main_node)
		main_node.free()
		return false

	var l2_hud := l2_match.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var l2_res_obj := l2_hud.get_node_or_null("%ResultObjectiveLabel") as Label if l2_hud != null else null
	if l2_res_obj == null or not l2_res_obj.text.contains("OBJECTIVE COMPLETE") or not l2_res_obj.text.contains("UNLOCKED: W2-L03"):
		push_error("Expected MatchHUD after clearing w2_l02 to show OBJECTIVE COMPLETE and UNLOCKED: W2-L03, got '%s'." % (l2_res_obj.text if l2_res_obj != null else "<null>"))
		root.remove_child(main_node)
		main_node.free()
		return false

	# Verify w2_l02 stays replayable, w2_l03 is [OPEN] & playable, locked w2_l04 and planned 2-5..2-10 remain blocked.
	l2_match.exit_to_menu_requested.emit()
	level_select = main_node.get_active_screen() as LevelSelect
	var cleared_l2_btn := level_select.get_level_button("w2_l02")
	if cleared_l2_btn == null or cleared_l2_btn.disabled or not cleared_l2_btn.text.contains("[CLEARED]"):
		push_error("Cleared w2_l02 must remain enabled, replayable, and marked [CLEARED].")
		root.remove_child(main_node)
		main_node.free()
		return false
	var open_l3_btn := level_select.get_level_button("w2_l03")
	if open_l3_btn == null or open_l3_btn.disabled or not open_l3_btn.text.contains("[OPEN]"):
		push_error("Unlocked w2_l03 must be enabled and marked [OPEN] after clearing w2_l02.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if not level_select.select_level_slot("w2_l03"):
		push_error("Expected unlocked w2_l03 to be selectable in LevelSelect.")
		root.remove_child(main_node)
		main_node.free()
		return false
	var sel_l3_opp := level_select.get_node_or_null("%SelectedOpponentLabel") as Label
	var sel_l3_obj := level_select.get_node_or_null("%SelectedObjectiveLabel") as Label
	if sel_l3_opp == null or not sel_l3_opp.text.contains("SURGE REGULATOR") or sel_l3_obj == null or not sel_l3_obj.text.contains("TIMED VICTORY") or not sel_l3_obj.text.contains("POWER GRID SURGE"):
		push_error("LevelSelect details for w2_l03 did not present SURGE REGULATOR, TIMED VICTORY, and POWER GRID SURGE.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if not level_select.get_level_button("w2_l04").disabled or level_select.select_level_slot("w2_l04") or main_node.show_campaign_match("w2_l04"):
		push_error("Locked level w2_l04 must remain disabled and unlaunchable after clearing w2_l02.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if not level_select.get_level_button("w2_l05").disabled or level_select.select_level_slot("w2_l05") or main_node.show_campaign_match("w2_l05"):
		push_error("Planned level w2_l05 must remain disabled and unlaunchable after clearing w2_l02.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Launch Level 2-3 (POWER SURGE), test Timed Victory timeout fail and timely win completion.
	if not level_select.play_selected_level():
		push_error("Expected unlocked w2_l03 (POWER SURGE) to launch from LevelSelect.")
		root.remove_child(main_node)
		main_node.free()
		return false
	var l3_match := main_node.get_active_screen() as MatchController
	if l3_match == null or l3_match.campaign_level_id != "w2_l03" or l3_match.opponent_name != "SURGE REGULATOR" or l3_match.get_active_environment_id() != "w2_power_surge":
		push_error("Expected PongMatch configured for w2_l03 (SURGE REGULATOR / w2_power_surge).")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Exceeding 70s active time limit fails Timed Victory without marking w2_l03 completed.
	_advance_to_playing(l3_match)
	l3_match.step_match(70.5)
	if l3_match.state != MatchControllerScript.MatchState.PLAYER_LOST or nav_mgr.is_level_completed("w2_l03"):
		push_error("Expiring 70s TIMED VICTORY limit on w2_l03 must fail match without recording completion.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Restart and win 5-2 within 70s -> completes w2_l03 and unlocks playable w2_l04 (CONDUIT BREAK).
	l3_match.start_new_match()
	for _a in range(2):
		_advance_to_playing(l3_match)
		l3_match.score_point(false)
	for _p in range(5):
		_advance_to_playing(l3_match)
		l3_match.score_point(true)
	if not nav_mgr.is_level_completed("w2_l03") or not nav_mgr.is_level_unlocked("w2_l04"):
		push_error("Winning w2_l03 5-2 within 70s must satisfy TIMED VICTORY and unlock w2_l04.")
		root.remove_child(main_node)
		main_node.free()
		return false

	var l3_hud := l3_match.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var l3_res_obj := l3_hud.get_node_or_null("%ResultObjectiveLabel") as Label if l3_hud != null else null
	if l3_res_obj == null or not l3_res_obj.text.contains("OBJECTIVE COMPLETE") or not l3_res_obj.text.contains("UNLOCKED: W2-L04"):
		push_error("Expected MatchHUD after clearing w2_l03 to show OBJECTIVE COMPLETE and UNLOCKED: W2-L04, got '%s'." % (l3_res_obj.text if l3_res_obj != null else "<null>"))
		root.remove_child(main_node)
		main_node.free()
		return false

	# Verify w2_l03 stays replayable, w2_l04 is [OPEN] & playable, and planned 2-5..2-10 remain blocked.
	l3_match.exit_to_menu_requested.emit()
	level_select = main_node.get_active_screen() as LevelSelect
	var cleared_l3_btn := level_select.get_level_button("w2_l03")
	if cleared_l3_btn == null or cleared_l3_btn.disabled or not cleared_l3_btn.text.contains("[CLEARED]"):
		push_error("Cleared w2_l03 must remain enabled, replayable, and marked [CLEARED].")
		root.remove_child(main_node)
		main_node.free()
		return false
	var open_l4_btn := level_select.get_level_button("w2_l04")
	if open_l4_btn == null or open_l4_btn.disabled or not open_l4_btn.text.contains("[OPEN]"):
		push_error("Unlocked w2_l04 must be enabled and marked [OPEN] after clearing w2_l03.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if not level_select.select_level_slot("w2_l04"):
		push_error("Expected unlocked w2_l04 to be selectable in LevelSelect.")
		root.remove_child(main_node)
		main_node.free()
		return false
	var sel_l4_opp := level_select.get_node_or_null("%SelectedOpponentLabel") as Label
	var sel_l4_obj := level_select.get_node_or_null("%SelectedObjectiveLabel") as Label
	if sel_l4_opp == null or not sel_l4_opp.text.contains("ARC BREAKER") or sel_l4_obj == null or not sel_l4_obj.text.contains("STANDARD VICTORY") or not sel_l4_obj.text.contains("ARC DISCHARGE"):
		push_error("LevelSelect details for w2_l04 did not present ARC BREAKER, STANDARD VICTORY, and ARC DISCHARGE.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if not level_select.get_level_button("w2_l05").disabled or level_select.select_level_slot("w2_l05") or main_node.show_campaign_match("w2_l05"):
		push_error("Locked level w2_l05 must remain disabled and unlaunchable after clearing w2_l03.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Launch Level 2-4 (CONDUIT BREAK) and verify completion marks [CLEARED] and unlocks playable w2_l05 (STATIC CLING).
	if not level_select.play_selected_level():
		push_error("Expected unlocked w2_l04 (CONDUIT BREAK) to launch from LevelSelect.")
		root.remove_child(main_node)
		main_node.free()
		return false
	var l4_match := main_node.get_active_screen() as MatchController
	if l4_match == null or l4_match.campaign_level_id != "w2_l04" or l4_match.opponent_name != "ARC BREAKER" or l4_match.get_active_environment_id() != "w2_conduit_break":
		push_error("Expected PongMatch configured for w2_l04 (ARC BREAKER / w2_conduit_break).")
		root.remove_child(main_node)
		main_node.free()
		return false

	for _a in range(2):
		_advance_to_playing(l4_match)
		l4_match.score_point(false)
	for _p in range(5):
		_advance_to_playing(l4_match)
		l4_match.score_point(true)
	if not nav_mgr.is_level_completed("w2_l04") or not nav_mgr.is_level_unlocked("w2_l05"):
		push_error("Winning w2_l04 5-2 must record completion and unlock w2_l05 in CampaignManager.")
		root.remove_child(main_node)
		main_node.free()
		return false

	var l4_hud := l4_match.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var l4_res_obj := l4_hud.get_node_or_null("%ResultObjectiveLabel") as Label if l4_hud != null else null
	if l4_res_obj == null or not l4_res_obj.text.contains("OBJECTIVE COMPLETE") or not l4_res_obj.text.contains("UNLOCKED: W2-L05"):
		push_error("Expected MatchHUD after clearing w2_l04 to show OBJECTIVE COMPLETE and UNLOCKED: W2-L05, got '%s'." % (l4_res_obj.text if l4_res_obj != null else "<null>"))
		root.remove_child(main_node)
		main_node.free()
		return false

	l4_match.exit_to_menu_requested.emit()
	level_select = main_node.get_active_screen() as LevelSelect
	var cleared_l4_btn := level_select.get_level_button("w2_l04")
	if cleared_l4_btn == null or cleared_l4_btn.disabled or not cleared_l4_btn.text.contains("[CLEARED]"):
		push_error("Cleared w2_l04 must remain enabled, replayable, and marked [CLEARED].")
		root.remove_child(main_node)
		main_node.free()
		return false
	var open_l5_btn := level_select.get_level_button("w2_l05")
	if open_l5_btn == null or open_l5_btn.disabled or not open_l5_btn.text.contains("[OPEN]"):
		push_error("Unlocked w2_l05 must be enabled and marked [OPEN] after clearing w2_l04.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if not level_select.select_level_slot("w2_l05"):
		push_error("Expected unlocked w2_l05 to be selectable in LevelSelect.")
		root.remove_child(main_node)
		main_node.free()
		return false
	var sel_l5_opp := level_select.get_node_or_null("%SelectedOpponentLabel") as Label
	var sel_l5_obj := level_select.get_node_or_null("%SelectedObjectiveLabel") as Label
	if sel_l5_opp == null or not sel_l5_opp.text.contains("MAGNETRON") or sel_l5_obj == null or not sel_l5_obj.text.contains("STANDARD VICTORY") or not sel_l5_obj.text.contains("STATIC CLING"):
		push_error("LevelSelect details for w2_l05 did not present MAGNETRON, STANDARD VICTORY, and STATIC CLING.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if not level_select.get_level_button("w2_l06").disabled or level_select.select_level_slot("w2_l06") or main_node.show_campaign_match("w2_l06"):
		push_error("Planned level w2_l06 must remain disabled and unlaunchable after clearing w2_l04.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Launch Level 2-5 (STATIC CLING) and verify completion marks [CLEARED] while w2_l06 remains PLANNED.
	if not level_select.play_selected_level():
		push_error("Expected unlocked w2_l05 (STATIC CLING) to launch from LevelSelect.")
		root.remove_child(main_node)
		main_node.free()
		return false
	var l5_match := main_node.get_active_screen() as MatchController
	if l5_match == null or l5_match.campaign_level_id != "w2_l05" or l5_match.opponent_name != "MAGNETRON" or l5_match.get_active_environment_id() != "w2_static_cling":
		push_error("Expected PongMatch configured for w2_l05 (MAGNETRON / w2_static_cling).")
		root.remove_child(main_node)
		main_node.free()
		return false

	for _a in range(3):
		_advance_to_playing(l5_match)
		l5_match.score_point(false)
	for _p in range(5):
		_advance_to_playing(l5_match)
		l5_match.score_point(true)
	if not nav_mgr.is_level_completed("w2_l05"):
		push_error("Winning w2_l05 5-3 must record completion in CampaignManager.")
		root.remove_child(main_node)
		main_node.free()
		return false

	var l5_hud := l5_match.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var l5_res_obj := l5_hud.get_node_or_null("%ResultObjectiveLabel") as Label if l5_hud != null else null
	if l5_res_obj == null or not l5_res_obj.text.contains("OBJECTIVE COMPLETE") or not l5_res_obj.text.contains("NEXT STAGE (W2-L06): PLANNED"):
		push_error("Expected MatchHUD after clearing w2_l05 to show OBJECTIVE COMPLETE and NEXT STAGE (W2-L06): PLANNED, got '%s'." % (l5_res_obj.text if l5_res_obj != null else "<null>"))
		root.remove_child(main_node)
		main_node.free()
		return false

	l5_match.exit_to_menu_requested.emit()
	level_select = main_node.get_active_screen() as LevelSelect
	var cleared_l5_btn := level_select.get_level_button("w2_l05")
	if cleared_l5_btn == null or cleared_l5_btn.disabled or not cleared_l5_btn.text.contains("[CLEARED]"):
		push_error("Cleared w2_l05 must remain enabled, replayable, and marked [CLEARED].")
		root.remove_child(main_node)
		main_node.free()
		return false
	if not level_select.get_level_button("w2_l06").disabled or level_select.select_level_slot("w2_l06") or main_node.show_campaign_match("w2_l06"):
		push_error("Planned level w2_l06 must remain disabled and unlaunchable after clearing w2_l05.")
		root.remove_child(main_node)
		main_node.free()
		return false

	root.remove_child(main_node)
	main_node.free()
	return true


func _test_world2_ten_theme_profiles_and_reduced_effects() -> bool:
	var manager := CampaignManager.new(TEST_SAVE_PATH)
	var world_2 := manager.get_world("world_02")
	var w2_theme := WorldThemeCatalog.get_theme_for_world("world_02")
	if w2_theme == null or w2_theme.theme_id != WorldThemeCatalog.WORLD_2_THEME_ID:
		push_error("Expected WorldThemeCatalog.get_theme_for_world('world_02') to return the_power_plant.")
		return false
	if w2_theme.get_environment_ids().size() != 10:
		push_error("Expected 10 World 2 environments, got %d." % w2_theme.get_environment_ids().size())
		return false

	var match_packed := load(PONG_MATCH_SCENE_PATH) as PackedScene
	var match_node := match_packed.instantiate() as MatchController
	root.add_child(match_node)
	match_node.configure_quick_match()
	var arena := match_node.get_node_or_null("Arena") as Arena
	var renderer := match_node.get_theme_renderer()
	var baseline_rect := arena.get_playfield_rect()

	var seen_variants: Dictionary = {}
	for idx in range(world_2.levels.size()):
		var lvl := world_2.levels[idx]
		if not w2_theme.validate_environment_config(lvl.environment_id):
			push_error("World 2 environment validation failed on %s." % lvl.environment_id)
			root.remove_child(match_node)
			match_node.free()
			return false
		match_node.configure_campaign_level(world_2, lvl)
		if match_node.get_active_theme_id() != WorldThemeCatalog.WORLD_2_THEME_ID or match_node.get_active_environment_id() != lvl.environment_id:
			push_error("Failed resolving Power Plant presentation for %s." % lvl.level_id)
			root.remove_child(match_node)
			match_node.free()
			return false
		if not renderer.visible or renderer.get_active_decoration_count() <= 0 or renderer.get_active_particle_count() <= 0:
			push_error("Expected active theme renderer visuals on %s." % lvl.environment_id)
			root.remove_child(match_node)
			match_node.free()
			return false
		var variant_key := renderer.get_active_variant_key()
		if variant_key == "none" or seen_variants.has(variant_key):
			push_error("Expected unique variant for %s, got %s." % [lvl.environment_id, variant_key])
			root.remove_child(match_node)
			match_node.free()
			return false
		seen_variants[variant_key] = true

		var boss_prof := match_node.get_active_boss_profile()
		if idx < 9 and bool(boss_prof.get("enabled", false)):
			push_error("Non-boss World 2 environment %s must not enable boss aura." % lvl.environment_id)
			root.remove_child(match_node)
			match_node.free()
			return false
		if idx == 9 and (not bool(boss_prof.get("enabled", false)) or str(boss_prof.get("title", "")) != "VOLTBERUS"):
			push_error("Expected Voltberus boss presentation on w2_voltberus_chamber.")
			root.remove_child(match_node)
			match_node.free()
			return false
		if arena.get_playfield_rect() != baseline_rect:
			push_error("World 2 theme altered Arena dimensions on %s." % lvl.environment_id)
			root.remove_child(match_node)
			match_node.free()
			return false

	# Verify reduced-effects scaling & cleanup back to Quick Match.
	var high_particles := renderer.get_active_particle_count()
	match_node.set_reduced_effects(true)
	if not renderer.visible or renderer.get_active_particle_count() >= high_particles or renderer.is_processing():
		push_error("Reduced-effects mode failed on World 2 theme.")
		root.remove_child(match_node)
		match_node.free()
		return false
	match_node.set_reduced_effects(false)

	match_node.configure_quick_match()
	if renderer.visible or renderer.get_active_particle_count() != 0:
		push_error("Returning to Quick Match from World 2 leaked theme effects.")
		root.remove_child(match_node)
		match_node.free()
		return false

	root.remove_child(match_node)
	match_node.free()
	return true


func _test_level_2_1_rally_accel_ramp_cap_and_reset() -> bool:
	var manager := CampaignManager.new(TEST_SAVE_PATH)
	var world_2 := manager.get_world("world_02")
	var level_2_1 := manager.get_level("w2_l01")

	var match_packed := load(PONG_MATCH_SCENE_PATH) as PackedScene
	var match_node := match_packed.instantiate() as MatchController
	root.add_child(match_node)
	match_node.configure_campaign_level(world_2, level_2_1)

	var ball := match_node.get_node_or_null("Ball") as Ball
	var arena := match_node.get_node_or_null("Arena") as Arena
	if ball == null or arena == null:
		push_error("Missing Ball or Arena in PongMatch.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not ball.is_rally_acceleration_enabled():
		push_error("Expected Ball rally acceleration enabled for w2_l01 (COLD START).")
		root.remove_child(match_node)
		match_node.free()
		return false

	_advance_to_playing(match_node)
	var start_speed := ball.get_effective_speed()
	if not is_equal_approx(start_speed, ball.starting_speed) or not is_equal_approx(ball.get_rally_acceleration_multiplier(), 1.0):
		push_error("Rally acceleration must start cleanly at 1.0x base starting speed.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# Keep ball centered inside arena during physics steps to isolate pure time ramp without scoring.
	for _i in range(4):
		ball.global_position = arena.get_center()
		ball._physics_process(0.1) # total 0.4s < 0.65s start delay
	if not is_equal_approx(ball.get_rally_acceleration_multiplier(), 1.0) or not is_equal_approx(ball.get_effective_speed(), start_speed):
		push_error("Rally acceleration must not ramp before start_delay_seconds elapses.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# Step past start delay -> speed and intensity gradually climb cleanly.
	for _i in range(30):
		ball.global_position = arena.get_center()
		ball._physics_process(0.1) # +3.0s -> 3.4s total (2.75s active ramp)
	var mid_speed := ball.get_effective_speed()
	var mid_mult := ball.get_rally_acceleration_multiplier()
	if mid_mult <= 1.05 or mid_speed <= start_speed + 10.0 or ball.get_rally_acceleration_intensity() <= 0.1:
		push_error("Expected gradual speed and electric visual intensity buildup during active rally.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not is_equal_approx(ball.velocity.length(), mid_speed):
		push_error("Ball.velocity magnitude did not synchronize with rally acceleration speed.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# Long rally hits configured multiplier cap (1.45) and max_speed_cap (390.0) without exceeding cap.
	for _i in range(160):
		ball.global_position = arena.get_center()
		ball._physics_process(0.1)
	if not is_equal_approx(ball.get_rally_acceleration_multiplier(), 1.45):
		push_error("Expected rally multiplier to clamp safely at 1.45, got %f." % ball.get_rally_acceleration_multiplier())
		root.remove_child(match_node)
		match_node.free()
		return false
	ball._current_speed = 360.0
	if ball.get_effective_speed() > ball.get_rally_acceleration_speed_cap() + 0.01:
		push_error("Expected rally acceleration to respect max_speed_cap=%f, got %f." % [ball.get_rally_acceleration_speed_cap(), ball.get_effective_speed()])
		root.remove_child(match_node)
		match_node.free()
		return false

	# Scoring a point resets ramp immediately and serves fresh point at 1.0x starting speed.
	ball._current_speed = ball.starting_speed
	match_node.score_point(true)
	if not is_equal_approx(ball.get_rally_acceleration_multiplier(), 1.0) or not is_equal_approx(ball.get_rally_acceleration_intensity(), 0.0):
		push_error("Scoring a point must reset rally acceleration state immediately.")
		root.remove_child(match_node)
		match_node.free()
		return false
	_advance_to_playing(match_node)
	if not is_equal_approx(ball.get_effective_speed(), ball.starting_speed) or not is_equal_approx(ball.get_rally_acceleration_elapsed(), 0.0):
		push_error("Next rally serve must start clean without accumulating prior point acceleration.")
		root.remove_child(match_node)
		match_node.free()
		return false

	root.remove_child(match_node)
	match_node.free()
	return true


func _test_rally_accel_pause_restart_end_composition_and_isolation() -> bool:
	var manager := CampaignManager.new(TEST_SAVE_PATH)
	var world_1 := manager.get_world("world_01")
	var level_1_1 := manager.get_level("w1_l01")
	var world_2 := manager.get_world("world_02")
	var level_2_1 := manager.get_level("w2_l01")

	var match_packed := load(PONG_MATCH_SCENE_PATH) as PackedScene
	var match_node := match_packed.instantiate() as MatchController
	root.add_child(match_node)
	match_node.configure_campaign_level(world_2, level_2_1)
	_advance_to_playing(match_node)

	var ball := match_node.get_node_or_null("Ball") as Ball
	var arena := match_node.get_node_or_null("Arena") as Arena

	# Ramp to noticeable speed.
	for _i in range(45):
		ball.global_position = arena.get_center()
		ball._physics_process(0.1)
	var mult_before_pause := ball.get_rally_acceleration_multiplier()
	var elapsed_before_pause := ball.get_rally_acceleration_elapsed()

	# 1. Pause/Resume must freeze rally acceleration without jumps.
	match_node.pause_match()
	match_node.step_match(5.0)
	ball._physics_process(5.0)
	if not is_equal_approx(ball.get_rally_acceleration_multiplier(), mult_before_pause) or not is_equal_approx(ball.get_rally_acceleration_elapsed(), elapsed_before_pause):
		push_error("Pause must freeze rally acceleration elapsed time and multiplier.")
		root.remove_child(match_node)
		match_node.free()
		return false
	match_node.resume_match()
	if not is_equal_approx(ball.get_rally_acceleration_multiplier(), mult_before_pause):
		push_error("Resume must preserve paused rally acceleration state without jump.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 2. Power-ups & boss modifiers compose cleanly without mutating or clobbering rally ramp.
	var ramped_base := ball.get_effective_speed()
	ball.set_speed_multiplier(1.28)
	if not is_equal_approx(ball.get_effective_speed(), minf(ramped_base * 1.28, ball.get_effective_speed_ceiling())):
		push_error("Power-up speed multiplier failed to compose cleanly with rally acceleration.")
		root.remove_child(match_node)
		match_node.free()
		return false
	ball.set_boss_zone_speed_multiplier(0.72)
	if not is_equal_approx(ball.get_effective_speed(), minf(ramped_base * 1.28 * 0.72, ball.get_effective_speed_ceiling())):
		push_error("Boss zone speed multiplier failed to compose alongside rally acceleration + power-up.")
		root.remove_child(match_node)
		match_node.free()
		return false
	ball.reset_power_up_modifiers()
	ball.reset_boss_modifiers()
	if not is_equal_approx(ball.get_effective_speed(), ramped_base):
		push_error("Clearing power-up or boss modifiers must preserve ongoing rally acceleration cleanly.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 3. Reduced effects toggle preserves speed logic safely and clears trail buffers.
	match_node.set_reduced_effects(true)
	if not is_equal_approx(ball.get_effective_speed(), ramped_base):
		push_error("Reduced-effects mode must not alter rally acceleration physics speed.")
		root.remove_child(match_node)
		match_node.free()
		return false
	match_node.set_reduced_effects(false)

	# 4. Restart clears rally ramp cleanly.
	match_node.start_new_match()
	if not is_equal_approx(ball.get_rally_acceleration_multiplier(), 1.0) or not is_equal_approx(ball.get_rally_acceleration_elapsed(), 0.0):
		push_error("Restarting match must reset rally acceleration.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 5. Match termination cleans up active ramp.
	_advance_to_playing(match_node)
	for _i in range(25):
		ball.global_position = arena.get_center()
		ball._physics_process(0.1)
	for _p in range(match_node.target_score):
		_advance_to_playing(match_node)
		match_node.score_point(true)
	if not is_equal_approx(ball.get_rally_acceleration_multiplier(), 1.0):
		push_error("Match end must reset rally acceleration state.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 6. Quick Match & World 1 isolation: switching back leaves rally acceleration disabled.
	match_node.configure_quick_match()
	_advance_to_playing(match_node)
	var qm_start := ball.get_effective_speed()
	for _i in range(40):
		ball.global_position = arena.get_center()
		ball._physics_process(0.1)
	if ball.is_rally_acceleration_enabled() or not is_equal_approx(ball.get_effective_speed(), qm_start):
		push_error("Quick Match must remain isolated from World 2 rally acceleration.")
		root.remove_child(match_node)
		match_node.free()
		return false

	match_node.configure_campaign_level(world_1, level_1_1)
	_advance_to_playing(match_node)
	var w1_start := ball.get_effective_speed()
	for _i in range(40):
		ball.global_position = arena.get_center()
		ball._physics_process(0.1)
	if ball.is_rally_acceleration_enabled() or not is_equal_approx(ball.get_effective_speed(), w1_start):
		push_error("World 1 levels must remain isolated from World 2 rally acceleration.")
		root.remove_child(match_node)
		match_node.free()
		return false

	root.remove_child(match_node)
	match_node.free()
	return true


func _test_level_2_2_live_wire_gameplay_powerups_and_objective() -> bool:
	var manager := CampaignManager.new(TEST_SAVE_PATH)
	var world_2 := manager.get_world("world_02")
	var level_2_2 := manager.get_level("w2_l02")
	if world_2 == null or level_2_2 == null:
		push_error("Missing world_02 or w2_l02 in CampaignManager.")
		return false

	var match_packed := load(PONG_MATCH_SCENE_PATH) as PackedScene
	var match_node := match_packed.instantiate() as MatchController
	root.add_child(match_node)
	match_node.configure_campaign_level(world_2, level_2_2)

	var ai_pad := match_node.get_node_or_null("AIPaddle") as AIPaddle
	var p_pad := match_node.get_node_or_null("PlayerPaddle") as PlayerPaddle
	var ball := match_node.get_node_or_null("Ball") as Ball
	var arena := match_node.get_node_or_null("Arena") as Arena
	var pu_mgr := match_node.get_power_up_manager()
	var hud := match_node.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD

	if ai_pad == null or p_pad == null or ball == null or arena == null or pu_mgr == null:
		push_error("Missing core gameplay nodes in PongMatch for w2_l02.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 1. Verify exact Level 2-2 AI & Ball difficulty tuning and rally acceleration isolation.
	if not is_equal_approx(ai_pad.max_speed, 206.0) or not is_equal_approx(ai_pad.reaction_smoothing, 9.0) or not is_equal_approx(ai_pad.reaction_dead_zone, 9.5):
		push_error("Level 2-2 AI speed/smoothing/dead_zone mismatch.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not is_equal_approx(ai_pad.reaction_delay, 0.05) or not is_equal_approx(ai_pad.prediction_accuracy, 0.32) or not is_equal_approx(ai_pad.mistake_probability, 0.06):
		push_error("Level 2-2 AI delay/prediction/mistake mismatch.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not is_equal_approx(ball.starting_speed, 214.0) or not is_equal_approx(ball.speed_increment, 10.0) or ball.is_rally_acceleration_enabled():
		push_error("Level 2-2 ball tuning mismatch or rally acceleration unexpectedly enabled.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 2. Verify PowerUpManager configuration & allowed pool enforcement.
	var allowed_pool: Array[String] = ["speed_boost", "energy_ball", "energy_shield", "paddle_boost"]
	if not pu_mgr.is_enabled() or not pu_mgr.visible or pu_mgr._max_simultaneous_pickups != 1:
		push_error("Level 2-2 must enable PowerUpManager with max_simultaneous_pickups == 1.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not is_equal_approx(pu_mgr._spawn_probability, 0.42) or not is_equal_approx(pu_mgr._spawn_cooldown, 8.0) or pu_mgr._allowed_types.size() != allowed_pool.size():
		push_error("Level 2-2 PowerUpManager timing/pool config mismatch.")
		root.remove_child(match_node)
		match_node.free()
		return false
	for id_str in allowed_pool:
		if not pu_mgr._allowed_types.has(id_str):
			push_error("PowerUpManager missing allowed type '%s' for w2_l02." % id_str)
			root.remove_child(match_node)
			match_node.free()
			return false

	_advance_to_playing(match_node)
	for _sample in range(20):
		pu_mgr.clear_all()
		var spawned := pu_mgr.spawn_random_pickup()
		if spawned == null or spawned.get_data() == null or not allowed_pool.has(spawned.get_data().power_up_id):
			push_error("Level 2-2 spawned unexpected power-up outside allowed pool: %s" % (spawned.get_data().power_up_id if spawned != null and spawned.get_data() != null else "<null>"))
			root.remove_child(match_node)
			match_node.free()
			return false
		if pu_mgr.spawn_random_pickup() != null:
			push_error("Level 2-2 must cap simultaneous arena pickups to 1.")
			root.remove_child(match_node)
			match_node.free()
			return false
	pu_mgr.clear_all()

	# 3. Verify all 4 allowed power-up effects activate, pause, expire, and clean up cleanly.
	var boost_eff := pu_mgr.activate_power_up("paddle_boost", -1)
	var spd_eff := pu_mgr.activate_power_up("speed_boost", -1)
	var energy_eff := pu_mgr.activate_power_up("energy_ball", -1)
	var shield_eff := pu_mgr.activate_power_up("energy_shield", -1)
	if boost_eff == null or spd_eff == null or energy_eff == null or shield_eff == null:
		push_error("Failed activating one of w2_l02's 4 allowed power-ups.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not is_equal_approx(p_pad.get_speed_multiplier(), 1.35) or not ball.is_energy_ball_enabled() or not pu_mgr.has_active_shield(-1):
		push_error("Level 2-2 active power-up effects did not apply to paddle/ball/shield.")
		root.remove_child(match_node)
		match_node.free()
		return false

	var rem_before_pause := boost_eff.remaining_seconds
	match_node.pause_match()
	match_node.step_match(4.0)
	if not is_equal_approx(boost_eff.remaining_seconds, rem_before_pause):
		push_error("Pausing w2_l02 must freeze active power-up timers.")
		root.remove_child(match_node)
		match_node.free()
		return false
	match_node.resume_match()

	# 4. Clean Victory objective early-fail trigger at AI == 4 (> 3 max) & clean 5-3 pass.
	for _a in range(4):
		_advance_to_playing(match_node)
		match_node.score_point(false)
	var obj_ev := match_node.get_objective_evaluator()
	var live_status := obj_ev.get_live_status(match_node.player_score, match_node.ai_score)
	if not bool(live_status.get("early_failed", false)):
		push_error("Expected w2_l02 Clean Victory to mark early failure as soon as AI scores 4.")
		root.remove_child(match_node)
		match_node.free()
		return false
	for _p in range(5):
		_advance_to_playing(match_node)
		match_node.score_point(true)
	if bool(match_node.get_last_objective_report().get("level_cleared", true)):
		push_error("Expected 5-4 score on w2_l02 to fail Clean Victory.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# Restart clears power-ups & resets Clean Victory cleanly, then 5-3 clears.
	match_node.start_new_match()
	if not pu_mgr.get_active_effects().is_empty() or not pu_mgr.get_active_pickups().is_empty() or not is_equal_approx(p_pad.get_speed_multiplier(), 1.0) or ball.is_energy_ball_enabled():
		push_error("Restarting w2_l02 must clear all power-ups and restore multipliers.")
		root.remove_child(match_node)
		match_node.free()
		return false

	for _a in range(3):
		_advance_to_playing(match_node)
		match_node.score_point(false)
	for _p in range(5):
		_advance_to_playing(match_node)
		match_node.score_point(true)
	var pass_report := match_node.get_last_objective_report()
	if not bool(pass_report.get("level_cleared", false)) or not bool(pass_report.get("objective_completed", false)):
		push_error("Expected 5-3 win on w2_l02 to pass Clean Victory (AI <= 3).")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 5. Quick Match isolation & World 1 preservation spot-check.
	match_node.configure_quick_match()
	var pu_hud_lbl := hud.get_node_or_null("%PowerUpHudLabel") as Label if hud != null else null
	if pu_mgr.is_enabled() or pu_mgr.visible or (pu_hud_lbl != null and pu_hud_lbl.visible):
		push_error("Switching from w2_l02 to Quick Match leaked power-up state.")
		root.remove_child(match_node)
		match_node.free()
		return false

	var w1_l10 := manager.get_level("w1_l10")
	if w1_l10 == null or w1_l10.is_powerups_enabled() or w1_l10.boss_id != "xeno_orb":
		push_error("World 1 Level 10 XENO-ORB contract must remain untouched.")
		root.remove_child(match_node)
		match_node.free()
		return false

	root.remove_child(match_node)
	match_node.free()
	return true


func _test_level_2_3_power_surge_cycle_pause_cleanup_and_compat() -> bool:
	var manager := CampaignManager.new(TEST_SAVE_PATH)
	var world_1 := manager.get_world("world_01")
	var level_1_1 := manager.get_level("w1_l01")
	var world_2 := manager.get_world("world_02")
	var level_2_3 := manager.get_level("w2_l03")
	if world_2 == null or level_2_3 == null:
		push_error("Missing world_02 or w2_l03 in CampaignManager.")
		return false

	var match_packed := load(PONG_MATCH_SCENE_PATH) as PackedScene
	var match_node := match_packed.instantiate() as MatchController
	root.add_child(match_node)
	match_node.configure_campaign_level(world_2, level_2_3)

	var ai_pad := match_node.get_node_or_null("AIPaddle") as AIPaddle
	var ball := match_node.get_node_or_null("Ball") as Ball
	var arena := match_node.get_node_or_null("Arena") as Arena
	var hazard_mgr := match_node.get_environment_hazard_manager()
	var theme_renderer := match_node.get_theme_renderer()
	var pu_mgr := match_node.get_power_up_manager()
	var hud := match_node.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var haz_hud_lbl := hud.get_node_or_null("%HazardStatusLabel") as Label if hud != null else null

	if ai_pad == null or ball == null or arena == null or hazard_mgr == null or theme_renderer == null:
		push_error("Missing core nodes or EnvironmentHazardManager in PongMatch for w2_l03.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 1. Verify exact Level 2-3 AI & Ball tuning and disabled power-ups/rally accel.
	if (
		not is_equal_approx(ai_pad.max_speed, 214.0)
		or not is_equal_approx(ai_pad.reaction_smoothing, 9.4)
		or not is_equal_approx(ai_pad.reaction_dead_zone, 9.0)
		or not is_equal_approx(ai_pad.reaction_delay, 0.05)
		or not is_equal_approx(ai_pad.prediction_accuracy, 0.36)
		or not is_equal_approx(ai_pad.mistake_probability, 0.05)
	):
		push_error("Level 2-3 AI tuning mismatch.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not is_equal_approx(ball.starting_speed, 220.0) or not is_equal_approx(ball.speed_increment, 11.0):
		push_error("Level 2-3 Ball tuning mismatch.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if ball.is_rally_acceleration_enabled() or (pu_mgr != null and pu_mgr.is_enabled()):
		push_error("Level 2-3 must keep rally acceleration and power-ups disabled.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not hazard_mgr.is_enabled() or hazard_mgr.get_state_name() != "NORMAL" or not is_equal_approx(hazard_mgr.get_state_timer(), 8.0):
		push_error("Level 2-3 must start EnvironmentHazardManager in NORMAL with 8.0s initial delay.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 2. Verify hazard timers do NOT tick during READY_SERVE before active gameplay begins.
	match_node.step_match(match_node.serve_countdown_seconds * 0.5)
	if hazard_mgr.get_state_name() != "NORMAL" or not is_equal_approx(hazard_mgr.get_state_timer(), 8.0):
		push_error("Hazard timers must not advance during READY_SERVE countdown.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# Record state transitions cleanly.
	var state_trace: Array[String] = []
	hazard_mgr.hazard_state_changed.connect(func(st_name: String, _info: Dictionary) -> void:
		state_trace.append(st_name)
	)

	_advance_to_playing(match_node)
	var base_speed := ball.get_effective_speed()
	if not is_equal_approx(base_speed, 220.0) or not is_equal_approx(ball.get_environment_speed_multiplier(), 1.0):
		push_error("Expected initial active play speed == 220.0 with 1.0x environment multiplier.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# Step 7.9s -> still NORMAL.
	for _i in range(79):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "NORMAL" or not is_equal_approx(ball.get_environment_speed_multiplier(), 1.0):
		push_error("Expected NORMAL before 8.0s active gameplay elapsed.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# Step +0.1s (8.0s total) -> transitions to WARNING (1.5s), ball speed still 1.0x, HUD & theme updated.
	ball.global_position = arena.get_center()
	match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "WARNING" or not is_equal_approx(hazard_mgr.get_state_timer(), 1.5):
		push_error("Expected WARNING (1.5s) at 8.0s active gameplay, got %s (%.2fs)." % [hazard_mgr.get_state_name(), hazard_mgr.get_state_timer()])
		root.remove_child(match_node)
		match_node.free()
		return false
	if not is_equal_approx(ball.get_environment_speed_multiplier(), 1.0):
		push_error("WARNING phase must not yet boost ball speed.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if str(theme_renderer.get_hazard_visual_state().get("state_name", "")) != "WARNING":
		push_error("Theme renderer did not receive WARNING hazard visual state.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if haz_hud_lbl == null or not haz_hud_lbl.visible or not haz_hud_lbl.text.contains("WARNING"):
		push_error("MatchHUD did not display Surge WARNING status.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 3. Verify pause/resume freezes hazard timers mid-WARNING and mid-SURGE.
	var warn_rem_before_pause := hazard_mgr.get_state_timer()
	match_node.pause_match()
	match_node.step_match(5.0)
	if hazard_mgr.get_state_name() != "WARNING" or not is_equal_approx(hazard_mgr.get_state_timer(), warn_rem_before_pause):
		push_error("Pause must freeze hazard state and timer.")
		root.remove_child(match_node)
		match_node.free()
		return false
	match_node.resume_match()

	# Advance 1.5s -> enters SURGE (2.5s), applies 1.15x ball speed & energized visuals/HUD.
	for _i in range(15):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "SURGE" or not is_equal_approx(hazard_mgr.get_state_timer(), 2.5):
		push_error("Expected SURGE (2.5s) after 1.5s WARNING, got %s (%.2fs)." % [hazard_mgr.get_state_name(), hazard_mgr.get_state_timer()])
		root.remove_child(match_node)
		match_node.free()
		return false
	if not is_equal_approx(ball.get_environment_speed_multiplier(), 1.15) or not is_equal_approx(ball.get_effective_speed(), 220.0 * 1.15):
		push_error("Expected SURGE to apply 1.15x ball speed (253.0), got %.2fx / %.2f." % [ball.get_environment_speed_multiplier(), ball.get_effective_speed()])
		root.remove_child(match_node)
		match_node.free()
		return false
	if not is_equal_approx(ball.velocity.length(), 220.0 * 1.15):
		push_error("Ball.velocity did not sync immediately to 1.15x surge speed.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if str(theme_renderer.get_hazard_visual_state().get("state_name", "")) != "SURGE":
		push_error("Theme renderer did not receive SURGE hazard visual state.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not haz_hud_lbl.text.contains("POWER SURGE") or not haz_hud_lbl.text.contains("+15%"):
		push_error("MatchHUD did not display POWER SURGE +15%% status, got '%s'." % haz_hud_lbl.text)
		root.remove_child(match_node)
		match_node.free()
		return false

	# Pause mid-SURGE -> frozen.
	var surge_rem := hazard_mgr.get_state_timer()
	match_node.pause_match()
	match_node.step_match(4.0)
	if hazard_mgr.get_state_name() != "SURGE" or not is_equal_approx(hazard_mgr.get_state_timer(), surge_rem):
		push_error("Pause mid-SURGE must freeze timer and state.")
		root.remove_child(match_node)
		match_node.free()
		return false
	match_node.resume_match()

	# 4. Verify non-interference with Power-Up & Boss Ball Modifier channels during active SURGE.
	ball.set_speed_multiplier(1.28)
	if not is_equal_approx(ball.get_effective_speed(), minf(220.0 * 1.28 * 1.15, ball.get_effective_speed_ceiling())):
		push_error("Power-up multiplier did not compose cleanly with active SURGE.")
		root.remove_child(match_node)
		match_node.free()
		return false
	ball.reset_power_up_modifiers()
	if not is_equal_approx(ball.get_environment_speed_multiplier(), 1.15) or not is_equal_approx(ball.get_effective_speed(), 220.0 * 1.15):
		push_error("Resetting power-up modifiers must NOT clobber active SURGE multiplier.")
		root.remove_child(match_node)
		match_node.free()
		return false

	ball.set_boss_ball_modifier(2.0, "electric_rail", Color(1.0, 0.88, 0.16, 1.0), true, 1)
	if not is_equal_approx(ball.get_effective_speed(), minf(220.0 * 2.0 * 1.15, ball.get_effective_speed_ceiling())):
		push_error("Boss Electric Rail modifier did not compose cleanly with active SURGE.")
		root.remove_child(match_node)
		match_node.free()
		return false
	ball.reset_boss_ball_modifier()
	if not is_equal_approx(ball.get_environment_speed_multiplier(), 1.15) or not is_equal_approx(ball.get_effective_speed(), 220.0 * 1.15):
		push_error("Resetting boss ball modifier must NOT clobber active SURGE multiplier.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 5. Complete 2.5s SURGE -> transitions to RECOVERY (7.0s), restores normal 1.0x speed & visuals.
	for _i in range(25):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "RECOVERY" or not is_equal_approx(hazard_mgr.get_state_timer(), 7.0):
		push_error("Expected RECOVERY (7.0s) after 2.5s SURGE, got %s (%.2fs)." % [hazard_mgr.get_state_name(), hazard_mgr.get_state_timer()])
		root.remove_child(match_node)
		match_node.free()
		return false
	if not is_equal_approx(ball.get_environment_speed_multiplier(), 1.0) or not is_equal_approx(ball.get_effective_speed(), 220.0):
		push_error("RECOVERY must restore normal 1.0x ball speed (220.0).")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 6. Complete 7.0s RECOVERY -> transitions RECOVERY -> NORMAL -> WARNING, then 1.5s -> SURGE Cycle 2 (no compounding).
	for _i in range(70):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "WARNING":
		push_error("Expected second WARNING cycle after 7.0s RECOVERY interval, got %s." % hazard_mgr.get_state_name())
		root.remove_child(match_node)
		match_node.free()
		return false
	for _i in range(15):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "SURGE" or hazard_mgr.get_surge_cycle_count() != 2:
		push_error("Expected Cycle 2 SURGE, got state=%s cycle=%d." % [hazard_mgr.get_state_name(), hazard_mgr.get_surge_cycle_count()])
		root.remove_child(match_node)
		match_node.free()
		return false
	if not is_equal_approx(ball.get_environment_speed_multiplier(), 1.15) or not is_equal_approx(ball.get_effective_speed(), 220.0 * 1.15):
		push_error("Cycle 2 SURGE must remain exact 1.15x without compounding!")
		root.remove_child(match_node)
		match_node.free()
		return false

	if state_trace != ["WARNING", "SURGE", "RECOVERY", "NORMAL", "WARNING", "SURGE"]:
		push_error("Unexpected 4-state cycle transition trace: %s" % str(state_trace))
		root.remove_child(match_node)
		match_node.free()
		return false

	# 7. Point scored mid-SURGE immediately clears ball multiplier, enters RECOVERY, and freezes across POINT_SCORED + READY_SERVE.
	match_node.score_point(true)
	if hazard_mgr.get_state_name() != "RECOVERY" or not is_equal_approx(ball.get_environment_speed_multiplier(), 1.0):
		push_error("Scoring a point during SURGE must immediately clear ball multiplier and enter RECOVERY.")
		root.remove_child(match_node)
		match_node.free()
		return false
	var rec_rem := hazard_mgr.get_state_timer()
	match_node.step_match(match_node.point_pause_seconds + match_node.serve_countdown_seconds * 0.5)
	if not is_equal_approx(hazard_mgr.get_state_timer(), rec_rem):
		push_error("Hazard timers must stay frozen during POINT_SCORED and READY_SERVE.")
		root.remove_child(match_node)
		match_node.free()
		return false
	_advance_to_playing(match_node)
	for _i in range(70):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "WARNING":
		push_error("Expected WARNING before testing point-scored-mid-warning reset.")
		root.remove_child(match_node)
		match_node.free()
		return false
	match_node.score_point(false)
	if hazard_mgr.get_state_name() != "NORMAL" or not is_equal_approx(ball.get_environment_speed_multiplier(), 1.0):
		push_error("Scoring a point during WARNING must reset cleanly to NORMAL.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 8. Reduced effects mode preserves surge physics speed while updating theme quality cleanly.
	_advance_to_playing(match_node)
	match_node.set_reduced_effects(true)
	for _i in range(95):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "SURGE" or not is_equal_approx(ball.get_environment_speed_multiplier(), 1.15) or theme_renderer.get_quality_mode() != WorldThemeData.QualityTier.REDUCED:
		push_error("Reduced effects mode broke SURGE physics multiplier or quality tier.")
		root.remove_child(match_node)
		match_node.free()
		return false
	match_node.set_reduced_effects(false)

	# 9. Restart clears active SURGE and restores NORMAL 1.0x state.
	match_node.start_new_match()
	if hazard_mgr.get_state_name() != "NORMAL" or not is_equal_approx(hazard_mgr.get_state_timer(), 8.0) or not is_equal_approx(ball.get_environment_speed_multiplier(), 1.0):
		push_error("Restarting w2_l03 must reset hazard cycle to NORMAL (8.0s) and clear ball modifier.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 10. Match end during active SURGE cleans up hazard manager, ball speed, HUD, and visuals.
	_advance_to_playing(match_node)
	for _i in range(95):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "SURGE":
		push_error("Failed reaching SURGE before match end cleanup check.")
		root.remove_child(match_node)
		match_node.free()
		return false
	for _p in range(match_node.target_score):
		_advance_to_playing(match_node)
		match_node.score_point(true)
	if hazard_mgr.is_enabled() or not is_equal_approx(ball.get_environment_speed_multiplier(), 1.0) or bool(theme_renderer.get_hazard_visual_state().get("enabled", false)) or (haz_hud_lbl != null and haz_hud_lbl.visible):
		push_error("Match end must fully disable hazard manager, reset ball multiplier, clear visuals, and hide HazardStatusLabel.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 11. Quick Match and World 1 isolation.
	match_node.configure_quick_match()
	_advance_to_playing(match_node)
	match_node.step_match(10.0)
	if hazard_mgr.is_enabled() or not is_equal_approx(ball.get_environment_speed_multiplier(), 1.0) or (haz_hud_lbl != null and haz_hud_lbl.visible):
		push_error("Quick Match leaked Power Grid Surge state.")
		root.remove_child(match_node)
		match_node.free()
		return false

	match_node.configure_campaign_level(world_1, level_1_1)
	_advance_to_playing(match_node)
	match_node.step_match(10.0)
	if hazard_mgr.is_enabled() or not is_equal_approx(ball.get_environment_speed_multiplier(), 1.0):
		push_error("World 1 levels must remain completely isolated from Power Grid Surge.")
		root.remove_child(match_node)
		match_node.free()
		return false

	root.remove_child(match_node)
	match_node.free()
	return true


func _test_level_2_4_conduit_break_arc_discharge_and_compat() -> bool:
	var manager := CampaignManager.new(TEST_SAVE_PATH)
	var world_1 := manager.get_world("world_01")
	var level_1_1 := manager.get_level("w1_l01")
	var world_2 := manager.get_world("world_02")
	var level_2_4 := manager.get_level("w2_l04")
	if world_2 == null or level_2_4 == null:
		push_error("Missing world_02 or w2_l04 in CampaignManager.")
		return false

	var match_packed := load(PONG_MATCH_SCENE_PATH) as PackedScene
	var match_node := match_packed.instantiate() as MatchController
	root.add_child(match_node)
	match_node.configure_campaign_level(world_2, level_2_4)

	var ai_pad := match_node.get_node_or_null("AIPaddle") as AIPaddle
	var ball := match_node.get_node_or_null("Ball") as Ball
	var arena := match_node.get_node_or_null("Arena") as Arena
	var hazard_mgr := match_node.get_environment_hazard_manager()
	var theme_renderer := match_node.get_theme_renderer()
	var pu_mgr := match_node.get_power_up_manager()
	var hud := match_node.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var haz_hud_lbl := hud.get_node_or_null("%HazardStatusLabel") as Label if hud != null else null

	if ai_pad == null or ball == null or arena == null or hazard_mgr == null or theme_renderer == null:
		push_error("Missing core nodes or EnvironmentHazardManager in PongMatch for w2_l04.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 1. Verify preserved Level 2-4 AI & Ball tuning and disabled rally accel / power-ups.
	if (
		not is_equal_approx(ai_pad.max_speed, 220.0)
		or not is_equal_approx(ai_pad.reaction_smoothing, 9.8)
		or not is_equal_approx(ai_pad.reaction_dead_zone, 8.5)
		or not is_equal_approx(ai_pad.reaction_delay, 0.04)
		or not is_equal_approx(ai_pad.prediction_accuracy, 0.40)
		or not is_equal_approx(ai_pad.mistake_probability, 0.05)
	):
		push_error("Level 2-4 AI tuning mismatch.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not is_equal_approx(ball.starting_speed, 226.0) or not is_equal_approx(ball.speed_increment, 12.0):
		push_error("Level 2-4 Ball tuning mismatch.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if ball.is_rally_acceleration_enabled() or (pu_mgr != null and pu_mgr.is_enabled()):
		push_error("Level 2-4 must keep rally acceleration and power-ups disabled.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not hazard_mgr.is_enabled() or hazard_mgr.get_hazard_type() != "arc_discharge" or hazard_mgr.get_state_name() != "NORMAL" or not is_equal_approx(hazard_mgr.get_state_timer(), 9.0):
		push_error("Level 2-4 must start EnvironmentHazardManager in NORMAL with 9.0s initial delay for arc_discharge.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 2. Hazard timers must NOT tick during READY_SERVE.
	match_node.step_match(match_node.serve_countdown_seconds * 0.5)
	if hazard_mgr.get_state_name() != "NORMAL" or not is_equal_approx(hazard_mgr.get_state_timer(), 9.0):
		push_error("Arc Discharge timers must not advance during READY_SERVE countdown.")
		root.remove_child(match_node)
		match_node.free()
		return false

	var state_trace: Array[String] = []
	var deflect_count := 0
	var last_deflect_dir := Vector2.ZERO
	hazard_mgr.hazard_state_changed.connect(func(st_name: String, _info: Dictionary) -> void:
		if state_trace.is_empty() or state_trace[state_trace.size() - 1] != st_name:
			state_trace.append(st_name)
	)
	hazard_mgr.arc_deflected.connect(func(_pos: Vector2, new_dir: Vector2, _cycle: int) -> void:
		deflect_count += 1
		last_deflect_dir = new_dir
	)

	_advance_to_playing(match_node)

	# 3. Step 8.9s -> still NORMAL, no zone, 1.0x speed.
	for _i in range(89):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "NORMAL" or hazard_mgr.get_hazard_zone_rect() != Rect2() or not is_equal_approx(ball.get_effective_speed(), 226.0):
		push_error("Expected NORMAL before 9.0s active gameplay elapsed.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 4. Step +0.1s (9.0s total) -> WARNING (1.5s), resolves Cycle 1 upper conduit zone with safe clearances.
	ball.global_position = arena.get_center()
	match_node.step_match(0.1)
	var warn_zone := hazard_mgr.get_hazard_zone_rect()
	var playfield := arena.get_playfield_rect()
	if hazard_mgr.get_state_name() != "WARNING" or not is_equal_approx(hazard_mgr.get_state_timer(), 1.5) or warn_zone.size == Vector2.ZERO:
		push_error("Expected WARNING (1.5s) with preview zone at 9.0s active gameplay.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if warn_zone.position.x < playfield.position.x + 48.0 or warn_zone.end.x > playfield.end.x - 48.0 or warn_zone.position.y < playfield.position.y + 20.0 or warn_zone.end.y > playfield.end.y - 20.0:
		push_error("Arc Discharge zone violated safe paddle or wall clearances: %s" % str(warn_zone))
		root.remove_child(match_node)
		match_node.free()
		return false
	if str(theme_renderer.get_hazard_visual_state().get("state_name", "")) != "WARNING" or theme_renderer.get_hazard_visual_state().get("zone_rect", Rect2()) != warn_zone:
		push_error("Theme renderer did not receive WARNING arc_discharge zone_rect.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if haz_hud_lbl == null or not haz_hud_lbl.visible or not haz_hud_lbl.text.contains("CONDUIT WARNING"):
		push_error("MatchHUD did not display CONDUIT WARNING status, got '%s'." % (haz_hud_lbl.text if haz_hud_lbl != null else "<null>"))
		root.remove_child(match_node)
		match_node.free()
		return false

	# Pause mid-WARNING freezes timer.
	var warn_rem := hazard_mgr.get_state_timer()
	match_node.pause_match()
	match_node.step_match(5.0)
	if hazard_mgr.get_state_name() != "WARNING" or not is_equal_approx(hazard_mgr.get_state_timer(), warn_rem):
		push_error("Pause mid-WARNING must freeze Arc Discharge timer.")
		root.remove_child(match_node)
		match_node.free()
		return false
	match_node.resume_match()

	# 5. Step 1.5s -> ACTIVE (2.0s), Cycle 1, exact same zone rect as WARNING, normal speed untouched.
	for _i in range(15):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	var active_zone := hazard_mgr.get_hazard_zone_rect()
	if hazard_mgr.get_state_name() != "ACTIVE" or not is_equal_approx(hazard_mgr.get_state_timer(), 2.0) or hazard_mgr.get_cycle_count() != 1 or active_zone != warn_zone:
		push_error("Expected ACTIVE (2.0s) Cycle 1 with matching preview zone.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not is_equal_approx(ball.get_environment_speed_multiplier(), 1.0) or not is_equal_approx(ball.get_effective_speed(), 226.0):
		push_error("ARC DISCHARGE must preserve ball speed (1.0x / 226.0).")
		root.remove_child(match_node)
		match_node.free()
		return false
	if haz_hud_lbl == null or not haz_hud_lbl.text.contains("ARC DISCHARGE"):
		push_error("MatchHUD did not display ARC DISCHARGE active status.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 6. Ball outside zone must NOT deflect.
	var outside_dir := Vector2(cos(deg_to_rad(10.0)), sin(deg_to_rad(10.0))).normalized()
	ball.set_direction(outside_dir)
	ball.global_position = Vector2(arena.get_center().x, arena.get_center().y + 110.0)
	match_node.step_match(0.05)
	if deflect_count != 0 or hazard_mgr.is_zone_discharged() or not ball.get_direction().is_equal_approx(outside_dir):
		push_error("Ball outside active Arc Discharge zone must remain unaffected.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 7. Fast ball crossing zone (anti-tunneling) deflects deterministically once, preserves horizontal sign & speed.
	var entry_dir := Vector2(cos(deg_to_rad(12.0)), sin(deg_to_rad(12.0))).normalized()
	ball.set_direction(entry_dir)
	ball.global_position = Vector2(active_zone.position.x - 14.0, active_zone.get_center().y - 24.0)
	match_node.step_match(0.05) # establishes _prev_ball_pos just outside left boundary
	ball.global_position = Vector2(active_zone.end.x + 14.0, active_zone.get_center().y - 24.0)
	match_node.step_match(0.05) # tunnels across entire zone in one step
	if deflect_count != 1 or not hazard_mgr.is_zone_discharged():
		push_error("Expected anti-tunneling Arc Discharge crossing to trigger exactly 1 deflection.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if last_deflect_dir.x <= 0.0 or is_equal_approx(last_deflect_dir.y, entry_dir.y) or absf(ball.get_travel_angle_deg()) > 50.05:
		push_error("Arc deflection must preserve horizontal travel sign, alter vertical angle, and stay within +-50 deg: %s" % str(last_deflect_dir))
		root.remove_child(match_node)
		match_node.free()
		return false
	if not is_equal_approx(ball.get_effective_speed(), 226.0) or not is_equal_approx(ball.velocity.length(), 226.0):
		push_error("Arc deflection must preserve effective ball speed (226.0).")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not haz_hud_lbl.text.contains("DISCHARGED"):
		push_error("MatchHUD did not update to DISCHARGED indicator after cycle trigger.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# Re-entering or lingering inside same active cycle must NOT trigger or compound again.
	var post_deflect_dir := ball.get_direction()
	ball.global_position = active_zone.get_center()
	match_node.step_match(0.2)
	if deflect_count != 1 or not ball.get_direction().is_equal_approx(post_deflect_dir):
		push_error("Arc Discharge must trigger at most once per active cycle (no repeat/compounding).")
		root.remove_child(match_node)
		match_node.free()
		return false

	# Pause mid-ACTIVE freezes timer.
	var active_rem := hazard_mgr.get_state_timer()
	match_node.pause_match()
	match_node.step_match(4.0)
	if hazard_mgr.get_state_name() != "ACTIVE" or not is_equal_approx(hazard_mgr.get_state_timer(), active_rem):
		push_error("Pause mid-ACTIVE must freeze Arc Discharge timer.")
		root.remove_child(match_node)
		match_node.free()
		return false
	match_node.resume_match()

	# 8. Complete remaining ACTIVE -> RECOVERY (7.0s), clears zone & discharge flag.
	for _i in range(17):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "RECOVERY" or hazard_mgr.get_hazard_zone_rect() != Rect2() or hazard_mgr.is_zone_discharged():
		push_error("Expected RECOVERY with cleared zone and discharged flag after ACTIVE ends.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 9. Complete 7.0s RECOVERY -> Cycle 2 WARNING -> ACTIVE in lower broken conduit, re-triggers cleanly.
	for _i in range(70):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	var cycle2_zone := hazard_mgr.get_hazard_zone_rect()
	if hazard_mgr.get_state_name() != "WARNING" or cycle2_zone == Rect2() or cycle2_zone.is_equal_approx(active_zone):
		push_error("Expected Cycle 2 WARNING at alternating lower conduit zone, got %s." % str(cycle2_zone))
		root.remove_child(match_node)
		match_node.free()
		return false
	for _i in range(15):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "ACTIVE" or hazard_mgr.get_cycle_count() != 2 or hazard_mgr.is_zone_discharged():
		push_error("Expected Cycle 2 ACTIVE with fresh un-discharged zone.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if state_trace != ["WARNING", "ACTIVE", "RECOVERY", "NORMAL", "WARNING", "ACTIVE"]:
		push_error("Unexpected Arc Discharge 4-state transition trace: %s" % str(state_trace))
		root.remove_child(match_node)
		match_node.free()
		return false

	# Verify modifier compatibility (Power-up + Boss Ball Modifier + Arc Discharge deflection).
	ball.set_speed_multiplier(1.28)
	ball.set_boss_ball_modifier(2.0, "electric_rail", Color(1.0, 0.88, 0.16, 1.0), true, 1)
	var modded_expected_speed := minf(226.0 * 1.28 * 2.0, ball.get_effective_speed_ceiling())
	ball.set_direction(Vector2(cos(deg_to_rad(-8.0)), sin(deg_to_rad(-8.0))).normalized())
	ball.global_position = cycle2_zone.get_center() + Vector2(0.0, 18.0)
	match_node.step_match(0.05)
	if deflect_count != 2 or not is_equal_approx(ball.get_effective_speed(), modded_expected_speed):
		push_error("Cycle 2 deflection failed or broke active Power-Up/Boss speed multipliers.")
		root.remove_child(match_node)
		match_node.free()
		return false
	ball.reset_power_up_modifiers()
	ball.reset_boss_ball_modifier()

	# 10. Point scored mid-ACTIVE resets zone/discharged state and enters RECOVERY; freezes during POINT_SCORED + READY_SERVE.
	match_node.score_point(true)
	if hazard_mgr.get_state_name() != "RECOVERY" or hazard_mgr.get_hazard_zone_rect() != Rect2() or hazard_mgr.is_zone_discharged():
		push_error("Scoring a point mid-ACTIVE must enter RECOVERY and clear zone/discharged state.")
		root.remove_child(match_node)
		match_node.free()
		return false
	var rec_rem := hazard_mgr.get_state_timer()
	match_node.step_match(match_node.point_pause_seconds + match_node.serve_countdown_seconds * 0.5)
	if not is_equal_approx(hazard_mgr.get_state_timer(), rec_rem):
		push_error("Arc Discharge timers must stay frozen during POINT_SCORED and READY_SERVE.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# Reduced effects + Restart + Match End cleanup.
	_advance_to_playing(match_node)
	match_node.set_reduced_effects(true)
	for _i in range(70):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "WARNING" or theme_renderer.get_quality_mode() != WorldThemeData.QualityTier.REDUCED:
		push_error("Reduced-effects mode failed on Level 2-4.")
		root.remove_child(match_node)
		match_node.free()
		return false
	match_node.set_reduced_effects(false)

	match_node.start_new_match()
	if hazard_mgr.get_state_name() != "NORMAL" or not is_equal_approx(hazard_mgr.get_state_timer(), 9.0) or hazard_mgr.get_cycle_count() != 0:
		push_error("Restarting w2_l04 must reset Arc Discharge to NORMAL (9.0s) and cycle 0.")
		root.remove_child(match_node)
		match_node.free()
		return false

	_advance_to_playing(match_node)
	for _i in range(105):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "ACTIVE":
		push_error("Failed reaching ACTIVE before match end cleanup check on w2_l04.")
		root.remove_child(match_node)
		match_node.free()
		return false
	for _p in range(match_node.target_score):
		_advance_to_playing(match_node)
		match_node.score_point(true)
	if hazard_mgr.is_enabled() or hazard_mgr.get_hazard_zone_rect() != Rect2() or bool(theme_renderer.get_hazard_visual_state().get("enabled", false)) or (haz_hud_lbl != null and haz_hud_lbl.visible):
		push_error("Match end on w2_l04 must disable hazard manager, clear zone/visuals, and hide HazardStatusLabel.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 11. Quick Match and World 1 isolation.
	match_node.configure_quick_match()
	_advance_to_playing(match_node)
	match_node.step_match(12.0)
	if hazard_mgr.is_enabled() or (haz_hud_lbl != null and haz_hud_lbl.visible):
		push_error("Quick Match leaked Arc Discharge state.")
		root.remove_child(match_node)
		match_node.free()
		return false

	match_node.configure_campaign_level(world_1, level_1_1)
	_advance_to_playing(match_node)
	match_node.step_match(12.0)
	if hazard_mgr.is_enabled():
		push_error("World 1 levels must remain completely isolated from Arc Discharge.")
		root.remove_child(match_node)
		match_node.free()
		return false

	root.remove_child(match_node)
	match_node.free()
	return true


func _test_level_2_5_static_cling_magnetic_field_and_compat() -> bool:
	var manager := CampaignManager.new(TEST_SAVE_PATH)
	var world_1 := manager.get_world("world_01")
	var level_1_1 := manager.get_level("w1_l01")
	var world_2 := manager.get_world("world_02")
	var level_2_3 := manager.get_level("w2_l03")
	var level_2_4 := manager.get_level("w2_l04")
	var level_2_5 := manager.get_level("w2_l05")
	if world_2 == null or level_2_5 == null:
		push_error("Missing world_02 or w2_l05 in CampaignManager.")
		return false

	var match_packed := load(PONG_MATCH_SCENE_PATH) as PackedScene
	var match_node := match_packed.instantiate() as MatchController
	root.add_child(match_node)
	match_node.configure_campaign_level(world_2, level_2_5)

	var ai_pad := match_node.get_node_or_null("AIPaddle") as AIPaddle
	var ball := match_node.get_node_or_null("Ball") as Ball
	var arena := match_node.get_node_or_null("Arena") as Arena
	var hazard_mgr := match_node.get_environment_hazard_manager()
	var theme_renderer := match_node.get_theme_renderer()
	var pu_mgr := match_node.get_power_up_manager()
	var hud := match_node.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var haz_hud_lbl := hud.get_node_or_null("%HazardStatusLabel") as Label if hud != null else null

	if ai_pad == null or ball == null or arena == null or hazard_mgr == null or theme_renderer == null:
		push_error("Missing core nodes or EnvironmentHazardManager in PongMatch for w2_l05.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 1. Verify Level 2-5 AI & Ball tuning, disabled rally accel / power-ups, and cyan+violet theme.
	if (
		not is_equal_approx(ai_pad.max_speed, 226.0)
		or not is_equal_approx(ai_pad.reaction_smoothing, 10.2)
		or not is_equal_approx(ai_pad.reaction_dead_zone, 8.0)
		or not is_equal_approx(ai_pad.reaction_delay, 0.04)
		or not is_equal_approx(ai_pad.prediction_accuracy, 0.44)
		or not is_equal_approx(ai_pad.mistake_probability, 0.04)
	):
		push_error("Level 2-5 AI tuning mismatch.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not is_equal_approx(ball.starting_speed, 230.0) or not is_equal_approx(ball.speed_increment, 12.5):
		push_error("Level 2-5 Ball tuning mismatch.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if ball.is_rally_acceleration_enabled() or (pu_mgr != null and pu_mgr.is_enabled()):
		push_error("Level 2-5 must keep rally acceleration and power-ups disabled.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not hazard_mgr.is_enabled() or hazard_mgr.get_hazard_type() != "magnetic_field" or hazard_mgr.get_state_name() != "NORMAL" or not is_equal_approx(hazard_mgr.get_state_timer(), 8.0):
		push_error("Level 2-5 must start EnvironmentHazardManager in NORMAL with 8.0s initial delay for magnetic_field.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if haz_hud_lbl == null or not haz_hud_lbl.visible or not haz_hud_lbl.text.contains("FIELD STABLE"):
		push_error("MatchHUD did not display initial FIELD STABLE status for w2_l05, got '%s'." % (haz_hud_lbl.text if haz_hud_lbl != null else "<null>"))
		root.remove_child(match_node)
		match_node.free()
		return false

	# 2. Hazard timers must NOT tick during READY_SERVE.
	match_node.step_match(match_node.serve_countdown_seconds * 0.5)
	if hazard_mgr.get_state_name() != "NORMAL" or not is_equal_approx(hazard_mgr.get_state_timer(), 8.0):
		push_error("Magnetic Field timers must not advance during READY_SERVE countdown.")
		root.remove_child(match_node)
		match_node.free()
		return false

	var state_trace: Array[String] = []
	hazard_mgr.hazard_state_changed.connect(func(st_name: String, _info: Dictionary) -> void:
		if state_trace.is_empty() or state_trace[state_trace.size() - 1] != st_name:
			state_trace.append(st_name)
	)

	_advance_to_playing(match_node)

	# 3. Step 7.9s -> still NORMAL, zero magnetic pole/zone, ball unaffected at center or near pole offset.
	var normal_dir := Vector2(cos(deg_to_rad(10.0)), sin(deg_to_rad(10.0))).normalized()
	ball.set_direction(normal_dir)
	for _i in range(79):
		ball.global_position = Vector2(arena.get_center().x, arena.get_center().y - 70.0)
		match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "NORMAL" or hazard_mgr.get_magnetic_pole_position() != Vector2.ZERO or not ball.get_direction().is_equal_approx(normal_dir):
		push_error("Magnetic attraction must not apply during NORMAL phase.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 4. Step +0.1s (8.0s total) -> WARNING (1.5s), resolves Cycle 1 upper midfield pole, HUD & visuals updated, ball NOT pulled during WARNING.
	ball.global_position = arena.get_center()
	match_node.step_match(0.1)
	var warn_pole := hazard_mgr.get_magnetic_pole_position()
	var warn_zone := hazard_mgr.get_hazard_zone_rect()
	var playfield := arena.get_playfield_rect()
	if hazard_mgr.get_state_name() != "WARNING" or not is_equal_approx(hazard_mgr.get_state_timer(), 1.5) or warn_pole == Vector2.ZERO:
		push_error("Expected WARNING (1.5s) with upcoming magnetic pole at 8.0s active gameplay.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if warn_pole.y >= arena.get_center().y:
		push_error("Expected Cycle 1 pole in upper midfield, got %s." % str(warn_pole))
		root.remove_child(match_node)
		match_node.free()
		return false
	if warn_zone.position.x < playfield.position.x + 48.0 or warn_zone.end.x > playfield.end.x - 48.0 or warn_zone.position.y < playfield.position.y + 20.0 or warn_zone.end.y > playfield.end.y - 20.0:
		push_error("Magnetic Field zone violated safe paddle or wall clearances: %s" % str(warn_zone))
		root.remove_child(match_node)
		match_node.free()
		return false
	ball.set_direction(normal_dir)
	ball.global_position = warn_pole + Vector2(0.0, 26.0)
	match_node.step_match(0.1)
	if not ball.get_direction().is_equal_approx(normal_dir):
		push_error("Magnetic attraction must NOT apply during WARNING.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if haz_hud_lbl == null or not haz_hud_lbl.text.contains("MAGNETIC WARNING"):
		push_error("MatchHUD did not display MAGNETIC WARNING status, got '%s'." % (haz_hud_lbl.text if haz_hud_lbl != null else "<null>"))
		root.remove_child(match_node)
		match_node.free()
		return false

	# Pause mid-WARNING freezes timer.
	var warn_rem := hazard_mgr.get_state_timer()
	match_node.pause_match()
	match_node.step_match(5.0)
	if hazard_mgr.get_state_name() != "WARNING" or not is_equal_approx(hazard_mgr.get_state_timer(), warn_rem):
		push_error("Pause mid-WARNING must freeze Magnetic Field timer.")
		root.remove_child(match_node)
		match_node.free()
		return false
	match_node.resume_match()

	# 5. Step remaining 1.4s -> ACTIVE (3.0s), Cycle 1, exact same pole as WARNING, normal speed preserved.
	for _i in range(14):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	var active_pole := hazard_mgr.get_magnetic_pole_position()
	if hazard_mgr.get_state_name() != "ACTIVE" or not is_equal_approx(hazard_mgr.get_state_timer(), 3.0) or hazard_mgr.get_cycle_count() != 1 or not active_pole.is_equal_approx(warn_pole):
		push_error("Expected ACTIVE (3.0s) Cycle 1 with matching WARNING pole.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not is_equal_approx(ball.get_environment_speed_multiplier(), 1.0) or not is_equal_approx(ball.get_effective_speed(), 230.0):
		push_error("STATIC CLING must preserve ball speed (1.0x / 230.0).")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not haz_hud_lbl.text.contains("STATIC CLING ACTIVE"):
		push_error("MatchHUD did not display STATIC CLING ACTIVE status, got '%s'." % haz_hud_lbl.text)
		root.remove_child(match_node)
		match_node.free()
		return false

	# 6. Ball outside active magnetic field stays completely unaffected.
	var out_dir := Vector2(cos(deg_to_rad(8.0)), sin(deg_to_rad(8.0))).normalized()
	ball.set_direction(out_dir)
	ball.global_position = arena.get_center() # 96px from upper pole (> 72+5 radius)
	match_node.step_match(0.05)
	if hazard_mgr.is_ball_in_magnetic_field() or not ball.get_direction().is_equal_approx(out_dir):
		push_error("Ball outside active magnetic field must remain completely unaffected.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 7. Smooth gradual curve toward pole (L->R), preserving speed and horizontal direction, and clamping <= 18 deg.
	ball.set_direction(Vector2.RIGHT)
	ball.global_position = active_pole + Vector2(-24.0, 32.0) # below upper pole -> curves upward (dir.y < 0)
	match_node.step_match(0.05)
	var dir_step1 := ball.get_direction()
	var step1_angle := absf(rad_to_deg(atan2(dir_step1.y, absf(dir_step1.x))))
	if dir_step1.x <= 0.0 or dir_step1.y >= 0.0 or step1_angle >= 3.0:
		push_error("Magnetic curve must be gradual per physics step (no instantaneous snap), preserving +X: %s (angle %.2f)." % [str(dir_step1), step1_angle])
		root.remove_child(match_node)
		match_node.free()
		return false
	if not is_equal_approx(ball.get_effective_speed(), 230.0) or not is_equal_approx(ball.velocity.length(), 230.0):
		push_error("Magnetic attraction must preserve effective ball speed (230.0).")
		root.remove_child(match_node)
		match_node.free()
		return false

	# Continue curving inside zone across multiple steps -> bends further toward pole, never exceeds 18.0 deg total.
	var prev_y_dir := dir_step1.y
	for _i in range(40):
		ball.global_position = active_pole + Vector2(0.0, 32.0)
		match_node.step_match(0.05)
	var curved_dir := ball.get_direction()
	var total_dev := hazard_mgr.get_cycle_deviation_deg()
	if curved_dir.y >= prev_y_dir or curved_dir.x <= 0.0 or total_dev > 18.001:
		push_error("Magnetic pull failed to curve further or exceeded 18 deg cap: dir=%s total_dev=%.2f." % [str(curved_dir), total_dev])
		root.remove_child(match_node)
		match_node.free()
		return false

	# Leaving zone stops attraction immediately without snapping back or compounding.
	ball.global_position = arena.get_center()
	match_node.step_match(0.1)
	if hazard_mgr.is_ball_in_magnetic_field() or not ball.get_direction().is_equal_approx(curved_dir):
		push_error("Exiting magnetic field must stop attraction cleanly without snapping back or compounding.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# Pause mid-ACTIVE freezes timer.
	var active_rem := hazard_mgr.get_state_timer()
	match_node.pause_match()
	match_node.step_match(4.0)
	if hazard_mgr.get_state_name() != "ACTIVE" or not is_equal_approx(hazard_mgr.get_state_timer(), active_rem):
		push_error("Pause mid-ACTIVE must freeze Magnetic Field timer.")
		root.remove_child(match_node)
		match_node.free()
		return false
	match_node.resume_match()

	# 8. Complete remaining ACTIVE -> RECOVERY (6.5s), clears active pole & HUD shows FIELD RECOVERING.
	for _i in range(10):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "RECOVERY" or not is_equal_approx(hazard_mgr.get_state_timer(), 6.5) or hazard_mgr.get_magnetic_pole_position() != Vector2.ZERO:
		push_error("Expected RECOVERY (6.5s) with cleared pole after ACTIVE ends.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if not haz_hud_lbl.text.contains("FIELD RECOVERING"):
		push_error("MatchHUD did not display FIELD RECOVERING status, got '%s'." % haz_hud_lbl.text)
		root.remove_child(match_node)
		match_node.free()
		return false

	# 9. Complete 6.5s RECOVERY -> Cycle 2 WARNING -> ACTIVE at alternating LOWER pole, test R->L curve + modifier compatibility.
	for _i in range(65):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	var cycle2_warn_pole := hazard_mgr.get_magnetic_pole_position()
	if hazard_mgr.get_state_name() != "WARNING" or cycle2_warn_pole == Vector2.ZERO or cycle2_warn_pole.y <= arena.get_center().y:
		push_error("Expected Cycle 2 WARNING at alternating lower midfield pole, got %s." % str(cycle2_warn_pole))
		root.remove_child(match_node)
		match_node.free()
		return false
	for _i in range(15):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	var cycle2_pole := hazard_mgr.get_magnetic_pole_position()
	if hazard_mgr.get_state_name() != "ACTIVE" or hazard_mgr.get_cycle_count() != 2 or not cycle2_pole.is_equal_approx(cycle2_warn_pole):
		push_error("Expected Cycle 2 ACTIVE with matching lower midfield pole.")
		root.remove_child(match_node)
		match_node.free()
		return false
	if state_trace != ["WARNING", "ACTIVE", "RECOVERY", "NORMAL", "WARNING", "ACTIVE"]:
		push_error("Unexpected Magnetic Field 4-state transition trace: %s" % str(state_trace))
		root.remove_child(match_node)
		match_node.free()
		return false

	# Verify R->L travel above lower pole curves downward (+Y), preserves -X and composes cleanly with Power-up + Boss multipliers.
	ball.set_speed_multiplier(1.28)
	ball.set_boss_ball_modifier(2.0, "electric_rail", Color(1.0, 0.88, 0.16, 1.0), true, 1)
	var modded_expected_speed := minf(230.0 * 1.28 * 2.0, ball.get_effective_speed_ceiling())
	ball.set_direction(Vector2.LEFT)
	ball.global_position = cycle2_pole + Vector2(20.0, -30.0) # above lower pole -> curves downward (+Y)
	for _i in range(8):
		ball.global_position = cycle2_pole + Vector2(0.0, -30.0)
		match_node.step_match(0.05)
	var rl_dir := ball.get_direction()
	if rl_dir.x >= 0.0 or rl_dir.y <= 0.0 or not is_equal_approx(ball.get_effective_speed(), modded_expected_speed) or hazard_mgr.get_cycle_deviation_deg() > 18.001:
		push_error("R->L magnetic pull or modifier compatibility failed: dir=%s speed=%.2f expected=%.2f" % [str(rl_dir), ball.get_effective_speed(), modded_expected_speed])
		root.remove_child(match_node)
		match_node.free()
		return false
	ball.reset_power_up_modifiers()
	ball.reset_boss_ball_modifier()

	# 10. Point scored mid-ACTIVE resets pole/deviation and enters RECOVERY; freezes during POINT_SCORED + READY_SERVE.
	match_node.score_point(true)
	if hazard_mgr.get_state_name() != "RECOVERY" or hazard_mgr.get_magnetic_pole_position() != Vector2.ZERO or not is_equal_approx(hazard_mgr.get_cycle_deviation_deg(), 0.0):
		push_error("Scoring a point mid-ACTIVE must enter RECOVERY and clear pole/deviation.")
		root.remove_child(match_node)
		match_node.free()
		return false
	var rec_rem := hazard_mgr.get_state_timer()
	match_node.step_match(match_node.point_pause_seconds + match_node.serve_countdown_seconds * 0.5)
	if not is_equal_approx(hazard_mgr.get_state_timer(), rec_rem):
		push_error("Magnetic Field timers must stay frozen during POINT_SCORED and READY_SERVE.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# Reduced effects + Restart + Match End cleanup.
	_advance_to_playing(match_node)
	match_node.set_reduced_effects(true)
	for _i in range(80):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "ACTIVE" or theme_renderer.get_quality_mode() != WorldThemeData.QualityTier.REDUCED:
		push_error("Reduced-effects mode failed during Level 2-5 lifecycle.")
		root.remove_child(match_node)
		match_node.free()
		return false
	ball.set_direction(Vector2.RIGHT)
	ball.global_position = hazard_mgr.get_magnetic_pole_position() + Vector2(0.0, 28.0)
	match_node.step_match(0.05)
	if ball.get_direction().y >= 0.0:
		push_error("Reduced-effects mode must preserve magnetic physics attraction.")
		root.remove_child(match_node)
		match_node.free()
		return false
	match_node.set_reduced_effects(false)

	match_node.start_new_match()
	if hazard_mgr.get_state_name() != "NORMAL" or not is_equal_approx(hazard_mgr.get_state_timer(), 8.0) or hazard_mgr.get_cycle_count() != 0:
		push_error("Restarting w2_l05 must reset Magnetic Field to NORMAL (8.0s) and cycle 0.")
		root.remove_child(match_node)
		match_node.free()
		return false

	_advance_to_playing(match_node)
	for _i in range(95):
		ball.global_position = arena.get_center()
		match_node.step_match(0.1)
	if hazard_mgr.get_state_name() != "ACTIVE":
		push_error("Failed reaching ACTIVE before match end cleanup check on w2_l05.")
		root.remove_child(match_node)
		match_node.free()
		return false
	for _p in range(match_node.target_score):
		_advance_to_playing(match_node)
		match_node.score_point(true)
	if hazard_mgr.is_enabled() or hazard_mgr.get_magnetic_pole_position() != Vector2.ZERO or bool(theme_renderer.get_hazard_visual_state().get("enabled", false)) or (haz_hud_lbl != null and haz_hud_lbl.visible):
		push_error("Match end on w2_l05 must disable hazard manager, clear pole/visuals, and hide HazardStatusLabel.")
		root.remove_child(match_node)
		match_node.free()
		return false

	# 11. Isolation checks: Power Surge (2-3), Conduit Break (2-4), Quick Match, and World 1 remain unaffected.
	match_node.configure_campaign_level(world_2, level_2_3)
	if hazard_mgr.get_hazard_type() != "power_grid_surge":
		push_error("Level 2-3 must still configure power_grid_surge cleanly.")
		root.remove_child(match_node)
		match_node.free()
		return false

	match_node.configure_campaign_level(world_2, level_2_4)
	if hazard_mgr.get_hazard_type() != "arc_discharge":
		push_error("Level 2-4 must still configure arc_discharge cleanly.")
		root.remove_child(match_node)
		match_node.free()
		return false

	match_node.configure_quick_match()
	_advance_to_playing(match_node)
	match_node.step_match(12.0)
	if hazard_mgr.is_enabled() or (haz_hud_lbl != null and haz_hud_lbl.visible):
		push_error("Quick Match leaked Magnetic Field state.")
		root.remove_child(match_node)
		match_node.free()
		return false

	match_node.configure_campaign_level(world_1, level_1_1)
	_advance_to_playing(match_node)
	match_node.step_match(12.0)
	if hazard_mgr.is_enabled():
		push_error("World 1 levels must remain completely isolated from Magnetic Field.")
		root.remove_child(match_node)
		match_node.free()
		return false

	root.remove_child(match_node)
	match_node.free()
	return true


