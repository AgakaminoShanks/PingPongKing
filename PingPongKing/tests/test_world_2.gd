extends SceneTree
## Focused headless verification suite for Stage 4F-5A:
## World 2: THE POWER PLANT — Playable Foundation, 10 Power Plant theme profiles,
## honest planned-level gating (2-2..2-10), and Level 2-1 (COLD START) Rally Acceleration.
## Run with: godot --headless --path . --script res://tests/test_world_2.gd

const MAIN_SCENE_PATH := "res://scenes/main/main.tscn"
const PONG_MATCH_SCENE_PATH := "res://scenes/game/pong_match.tscn"
const TEST_SAVE_PATH := "user://test_world2_stage4f5a.json"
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
	)
	_cleanup_save_files()
	if passed:
		print("All Stage 4F-5A World 2 Power Plant & Cold Start tests passed.")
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
			if lvl.is_placeholder or not lvl.has_rally_acceleration():
				push_error("Level 2-1 (COLD START) must be playable and enable rally acceleration.")
				return false
		else:
			if not lvl.is_placeholder:
				push_error("Planned World 2 level %s must remain is_placeholder == true in Stage 4F-5A." % lvl.level_id)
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

	# 2. Verify Main / WorldSelect / LevelSelect flow into World 2, PLANNED gating, and Level 2-1 completion feedback.
	var main_packed := load(MAIN_SCENE_PATH) as PackedScene
	if main_packed == null:
		push_error("Failed loading Main scene.")
		return false
	var main_node := main_packed.instantiate()
	root.add_child(main_node)
	var nav_mgr: CampaignManager = main_node.configure_campaign_save_path(TEST_COMPAT_SAVE_PATH)

	# Planned levels must never be launchable even if unlocked in data.
	if main_node.show_campaign_match("w2_l02") or main_node.show_campaign_match("w2_l10"):
		push_error("Planned levels w2_l02..w2_l10 must not be launchable through Main.show_campaign_match().")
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
	var l10_btn := level_select.get_level_button("w2_l10")
	if l1_btn == null or l1_btn.disabled or not l1_btn.text.contains("COLD START"):
		push_error("Expected w2_l01 (COLD START) button enabled in World 2 LevelSelect.")
		root.remove_child(main_node)
		main_node.free()
		return false
	if l2_btn == null or not l2_btn.disabled or not l2_btn.text.contains("[PLANNED]"):
		push_error("Expected w2_l02 button disabled and marked [PLANNED].")
		root.remove_child(main_node)
		main_node.free()
		return false
	if l10_btn == null or not l10_btn.disabled or not l10_btn.text.contains("[PLANNED]"):
		push_error("Expected w2_l10 button disabled and marked [PLANNED].")
		root.remove_child(main_node)
		main_node.free()
		return false
	if level_select.select_level_slot("w2_l02"):
		push_error("Planned level w2_l02 must not be selectable in LevelSelect.")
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

	# Winning w2_l01 clears it and shows planned status for next stage instead of falsely claiming it is playable.
	for _p in range(w2_match.target_score):
		_advance_to_playing(w2_match)
		w2_match.score_point(true)
	if not nav_mgr.is_level_completed("w2_l01"):
		push_error("Winning w2_l01 must record completion in CampaignManager.")
		root.remove_child(main_node)
		main_node.free()
		return false
	var hud := w2_match.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var res_obj := hud.get_node_or_null("%ResultObjectiveLabel") as Label if hud != null else null
	if res_obj == null or not res_obj.text.contains("PLANNED"):
		push_error("Expected MatchHUD completion result after w2_l01 to label next stage w2_l02 as PLANNED.")
		root.remove_child(main_node)
		main_node.free()
		return false

	# Verify planned stage 2-2 remains blocked even after clearing 2-1.
	w2_match.exit_to_menu_requested.emit()
	level_select = main_node.get_active_screen() as LevelSelect
	if level_select.get_level_button("w2_l01").disabled or not level_select.get_level_button("w2_l02").disabled or level_select.select_level_slot("w2_l02"):
		push_error("After clearing 2-1, w2_l01 must remain replayable while planned w2_l02 stays disabled.")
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
