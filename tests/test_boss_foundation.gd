extends SceneTree
## Focused headless verification suite for Stage 4F-1 Boss Foundation Architecture & XENO-ORB Vertical Slice.
## Run with: godot --headless --path . --script res://tests/test_boss_foundation.gd

const PONG_MATCH_SCENE_PATH := "res://scenes/game/pong_match.tscn"
const TEST_SAVE_PATH := "user://test_boss_stage4f1.json"
const MatchControllerScript := preload("res://scripts/game/match_controller.gd")


func _initialize() -> void:
	_run_all_tests.call_deferred()


func _run_all_tests() -> void:
	_cleanup_save_files()
	var passed := (
		_test_boss_data_and_catalog_contracts()
		and _test_five_stage_ability_lifecycle_and_telegraph_precedence()
		and _test_cooldown_and_overlap_enforcement()
		and _test_spore_cloud_bounds_slowdown_and_counter_dispersal()
		and _test_boss_cleanup_on_restart_and_match_completion()
		and _test_pause_resume_freezes_boss_timers()
		and _test_xeno_orb_level10_config_and_objectives()
		and _test_quick_match_isolation_after_boss()
		and _test_powerup_interaction_extension_points()
	)
	_cleanup_save_files()
	if passed:
		print("All Stage 4F-1 boss foundation & XENO-ORB tests passed.")
	quit(0 if passed else 1)


func _cleanup_save_files() -> void:
	for path in [TEST_SAVE_PATH, "%s.bak" % TEST_SAVE_PATH, "%s.tmp" % TEST_SAVE_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _instantiate_match() -> MatchController:
	var packed := load(PONG_MATCH_SCENE_PATH) as PackedScene
	if packed == null:
		return null
	var match_node := packed.instantiate() as MatchController
	if match_node == null:
		return null
	root.add_child(match_node)
	return match_node


func _free_match(match_node: Node) -> void:
	if match_node != null:
		if match_node.get_parent() == root:
			root.remove_child(match_node)
		match_node.free()


func _advance_to_playing(match_node: MatchController) -> void:
	if match_node.state == MatchControllerScript.MatchState.POINT_SCORED:
		match_node.step_match(match_node.point_pause_seconds + 0.05)
	if match_node.state == MatchControllerScript.MatchState.READY_SERVE:
		match_node.step_match(match_node.serve_countdown_seconds + 0.05)


func _test_boss_data_and_catalog_contracts() -> bool:
	var xeno := BossCatalog.get_boss("xeno_orb")
	if xeno == null or xeno.display_name != "XENO-ORB" or xeno.level_id != "w1_l10":
		push_error("Expected XENO-ORB boss definition mapped to w1_l10.")
		return false

	var roundtrip := BossData.from_dict(xeno.to_dict())
	if roundtrip.boss_id != "xeno_orb" or roundtrip.abilities.size() != xeno.abilities.size():
		push_error("BossData serialization round-trip failed for XENO-ORB.")
		return false

	var spore := xeno.get_ability_by_id("spore_cloud")
	if spore == null or spore.category != BossAbilityData.AbilityCategory.ZONE_TERRAIN:
		push_error("Expected XENO-ORB signature ability spore_cloud in ZONE_TERRAIN category.")
		return false
	if spore.telegraph_duration <= 0.0 or spore.active_duration <= 0.0 or spore.cooldown_duration <= 0.0:
		push_error("Spore Cloud must define positive telegraph, active, and cooldown durations.")
		return false

	var cmp_mgr := CampaignManager.new(TEST_SAVE_PATH)
	var world_1 := cmp_mgr.get_world("world_01")
	if world_1 == null:
		push_error("Missing world_01 in Boss Catalog check.")
		return false
	for idx in range(world_1.levels.size()):
		var lvl := world_1.levels[idx]
		if idx < 9 and lvl.has_boss():
			push_error("Non-boss level %s must not have a boss_id." % lvl.level_id)
			return false
		if idx == 9 and (not lvl.has_boss() or lvl.boss_id != "xeno_orb"):
			push_error("Expected w1_l10 to link boss_id == 'xeno_orb'.")
			return false

	return true


func _test_five_stage_ability_lifecycle_and_telegraph_precedence() -> bool:
	var match_node := _instantiate_match()
	if match_node == null:
		push_error("Failed to instantiate PongMatch.")
		return false

	var cmp_mgr := CampaignManager.new(TEST_SAVE_PATH)
	var world_1 := cmp_mgr.get_world("world_01")
	var l10 := cmp_mgr.get_level("w1_l10")
	match_node.configure_campaign_level(world_1, l10)
	_advance_to_playing(match_node)

	var boss_mgr := match_node.get_boss_manager()
	if boss_mgr == null or not boss_mgr.is_enabled():
		push_error("BossManager must be enabled on w1_l10.")
		_free_match(match_node)
		return false

	var observed_states := []
	boss_mgr.ability_state_changed.connect(func(_id: String, new_state: int, _info: Dictionary) -> void:
		if observed_states.is_empty() or int(observed_states[observed_states.size() - 1]) != new_state:
			observed_states.append(new_state)
	)

	var rt := boss_mgr.get_ability_runtime("spore_cloud")
	if rt == null or rt.state != BossAbilityRuntime.AbilityState.IDLE:
		push_error("Expected spore_cloud to begin in IDLE state.")
		_free_match(match_node)
		return false

	if not boss_mgr.trigger_ability_by_id("spore_cloud"):
		push_error("Failed to trigger spore_cloud from IDLE.")
		_free_match(match_node)
		return false

	# Telegraph must strictly precede Cast/Active: zone is present but NOT an active hazard yet.
	if rt.state != BossAbilityRuntime.AbilityState.TELEGRAPH:
		push_error("Expected TELEGRAPH immediately after trigger.")
		_free_match(match_node)
		return false
	var zones := boss_mgr.get_active_zones()
	if zones.size() != 1 or zones[0].is_active_hazard():
		push_error("Spore Cloud zone must NOT apply hazard during TELEGRAPH.")
		_free_match(match_node)
		return false

	# Advance through Telegraph into Cast, then Active, then Cooldown, then back to Idle.
	boss_mgr.step_boss(rt.data.telegraph_duration + 0.02, true)
	if rt.state != BossAbilityRuntime.AbilityState.CAST:
		push_error("Expected CAST after TELEGRAPH duration.")
		_free_match(match_node)
		return false
	if zones[0].is_active_hazard():
		push_error("Zone must wait until ACTIVE phase before becoming a hazard.")
		_free_match(match_node)
		return false

	boss_mgr.step_boss(rt.data.cast_duration + 0.02, true)
	if rt.state != BossAbilityRuntime.AbilityState.ACTIVE or not zones[0].is_active_hazard():
		push_error("Expected ACTIVE hazard state after CAST duration.")
		_free_match(match_node)
		return false

	boss_mgr.step_boss(rt.data.active_duration + 0.05, true)
	if rt.state != BossAbilityRuntime.AbilityState.COOLDOWN or not boss_mgr.get_active_zones().is_empty():
		push_error("Expected COOLDOWN and zone cleanup after ACTIVE expiration.")
		_free_match(match_node)
		return false

	boss_mgr.step_boss(rt.data.cooldown_duration + 0.05, true)
	if rt.state != BossAbilityRuntime.AbilityState.IDLE:
		push_error("Expected return to IDLE after COOLDOWN duration.")
		_free_match(match_node)
		return false

	var expected_order := [
		BossAbilityRuntime.AbilityState.TELEGRAPH,
		BossAbilityRuntime.AbilityState.CAST,
		BossAbilityRuntime.AbilityState.ACTIVE,
		BossAbilityRuntime.AbilityState.COOLDOWN,
		BossAbilityRuntime.AbilityState.IDLE,
	]
	for s in expected_order:
		if not observed_states.has(s):
			push_error("Missing lifecycle state %d in signal sequence %s." % [s, str(observed_states)])
			_free_match(match_node)
			return false

	# Idle wait must not have been consumed during TELEGRAPH/CAST/ACTIVE/COOLDOWN.
	boss_mgr.step_boss(0.5, true)
	if rt.state != BossAbilityRuntime.AbilityState.IDLE:
		push_error("Next ability triggered prematurely before idle-wait delay elapsed.")
		_free_match(match_node)
		return false

	boss_mgr.step_boss(1.1, true)
	if rt.state != BossAbilityRuntime.AbilityState.TELEGRAPH:
		push_error("Expected next ability to enter TELEGRAPH after idle-wait delay elapsed.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_cooldown_and_overlap_enforcement() -> bool:
	var match_node := _instantiate_match()
	if match_node == null:
		return false

	var cmp_mgr := CampaignManager.new(TEST_SAVE_PATH)
	match_node.configure_campaign_level(cmp_mgr.get_world("world_01"), cmp_mgr.get_level("w1_l10"))
	_advance_to_playing(match_node)
	var boss_mgr := match_node.get_boss_manager()
	var rt := boss_mgr.get_ability_runtime("spore_cloud")

	if not boss_mgr.trigger_ability_by_id("spore_cloud"):
		_free_match(match_node)
		return false
	if boss_mgr.trigger_ability_by_id("spore_cloud"):
		push_error("Re-triggering an ability already in TELEGRAPH must be blocked.")
		_free_match(match_node)
		return false

	boss_mgr.step_boss(rt.data.telegraph_duration + 0.05, true)
	boss_mgr.step_boss(rt.data.cast_duration + 0.05, true)
	boss_mgr.step_boss(rt.data.active_duration + 0.05, true)
	if rt.state != BossAbilityRuntime.AbilityState.COOLDOWN:
		push_error("Expected COOLDOWN before cooldown check.")
		_free_match(match_node)
		return false
	if boss_mgr.trigger_ability_by_id("spore_cloud"):
		push_error("Cooldown enforcement failed: triggered ability while in COOLDOWN.")
		_free_match(match_node)
		return false

	# Even with a large cooldown-expiry delta, finishing COOLDOWN must stay IDLE on that update.
	boss_mgr.step_boss(rt.data.cooldown_duration + 5.0, true)
	if rt.state != BossAbilityRuntime.AbilityState.IDLE:
		push_error("Large cooldown-expiry delta must leave ability in IDLE for that update.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_spore_cloud_bounds_slowdown_and_counter_dispersal() -> bool:
	var match_node := _instantiate_match()
	if match_node == null:
		return false

	var cmp_mgr := CampaignManager.new(TEST_SAVE_PATH)
	match_node.configure_campaign_level(cmp_mgr.get_world("world_01"), cmp_mgr.get_level("w1_l10"))
	_advance_to_playing(match_node)

	var boss_mgr := match_node.get_boss_manager()
	var arena := match_node.get_node_or_null("Arena") as Arena
	var ball := match_node.get_node_or_null("Ball") as Ball
	var rt := boss_mgr.get_ability_runtime("spore_cloud")

	if not boss_mgr.trigger_ability_by_id("spore_cloud"):
		_free_match(match_node)
		return false

	var zones := boss_mgr.get_active_zones()
	var zone := zones[0]
	var zrect := zone.get_zone_rect()
	var playfield := arena.get_playfield_rect()
	if (
		zrect.position.x < playfield.position.x + BossManager.MIN_ZONE_PADDLE_MARGIN_X - 0.1
		or zrect.end.x > playfield.end.x - BossManager.MIN_ZONE_PADDLE_MARGIN_X + 0.1
		or zrect.position.y < playfield.position.y + BossManager.MIN_ZONE_WALL_MARGIN_Y - 0.1
		or zrect.end.y > playfield.end.y - BossManager.MIN_ZONE_WALL_MARGIN_Y + 0.1
	):
		push_error("Spore Cloud zone violated safe paddle/wall arena margins: %s." % str(zrect))
		_free_match(match_node)
		return false

	# Advance into ACTIVE phase and place ball inside cloud -> 0.72x slowdown must apply.
	boss_mgr.step_boss(rt.data.telegraph_duration + 0.02, true)
	boss_mgr.step_boss(rt.data.cast_duration + 0.02, true)
	ball.global_position = zrect.get_center()
	boss_mgr.step_boss(0.02, true)
	if not is_equal_approx(ball.get_boss_zone_speed_multiplier(), 0.72):
		push_error("Expected Spore Cloud to set ball boss_zone_speed_multiplier to 0.72, got %f." % ball.get_boss_zone_speed_multiplier())
		_free_match(match_node)
		return false

	# Moving ball outside cloud restores 1.0x speed immediately.
	ball.global_position = Vector2(arena.get_center().x, arena.get_top_y() + 6.0)
	if zone.contains_point(ball.global_position, ball.ball_radius):
		ball.global_position = Vector2(arena.get_center().x, arena.get_bottom_y() - 6.0)
	boss_mgr.step_boss(0.02, true)
	if not is_equal_approx(ball.get_boss_zone_speed_multiplier(), 1.0):
		push_error("Leaving Spore Cloud must restore ball speed multiplier to 1.0.")
		_free_match(match_node)
		return false

	# Re-enter cloud and counter-disperse via 2 clean player paddle returns.
	ball.global_position = zrect.get_center()
	boss_mgr.step_boss(0.02, true)
	boss_mgr.on_paddle_bounced(-1)
	if rt.state != BossAbilityRuntime.AbilityState.ACTIVE or rt.counter_progress != 1:
		push_error("Expected first player return to advance Spore Cloud counter to 1/2.")
		_free_match(match_node)
		return false
	boss_mgr.on_paddle_bounced(-1)
	if rt.state != BossAbilityRuntime.AbilityState.COOLDOWN or not boss_mgr.get_active_zones().is_empty():
		push_error("Expected second player return to disperse Spore Cloud early into COOLDOWN.")
		_free_match(match_node)
		return false
	if not is_equal_approx(ball.get_boss_zone_speed_multiplier(), 1.0):
		push_error("Dispersing Spore Cloud must immediately restore ball boss_zone_speed_multiplier to 1.0.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_boss_cleanup_on_restart_and_match_completion() -> bool:
	var match_node := _instantiate_match()
	if match_node == null:
		return false

	var cmp_mgr := CampaignManager.new(TEST_SAVE_PATH)
	match_node.configure_campaign_level(cmp_mgr.get_world("world_01"), cmp_mgr.get_level("w1_l10"))
	_advance_to_playing(match_node)

	var boss_mgr := match_node.get_boss_manager()
	var ball := match_node.get_node_or_null("Ball") as Ball
	var rt := boss_mgr.get_ability_runtime("spore_cloud")
	boss_mgr.trigger_ability_by_id("spore_cloud")
	boss_mgr.step_boss(rt.data.telegraph_duration + 0.02, true)
	boss_mgr.step_boss(rt.data.cast_duration + 0.02, true)
	ball.global_position = rt.target_rect.get_center()
	boss_mgr.step_boss(0.02, true)

	if boss_mgr.get_active_zones().is_empty() or is_equal_approx(ball.get_boss_zone_speed_multiplier(), 1.0):
		push_error("Setup failed: expected active zone and slowed ball prior to restart check.")
		_free_match(match_node)
		return false

	# 1. Restart cleanup check
	match_node.start_new_match()
	if not boss_mgr.get_active_zones().is_empty() or not is_equal_approx(ball.get_boss_zone_speed_multiplier(), 1.0) or rt.state != BossAbilityRuntime.AbilityState.IDLE:
		push_error("Match restart must clear active boss zones, restore ball modifiers, and reset abilities to IDLE.")
		_free_match(match_node)
		return false

	# 2. Match completion cleanup + post-termination execution lock check
	_advance_to_playing(match_node)
	boss_mgr.trigger_ability_by_id("spore_cloud")
	boss_mgr.step_boss(rt.data.telegraph_duration + 0.02, true)
	boss_mgr.step_boss(rt.data.cast_duration + 0.02, true)
	ball.global_position = rt.target_rect.get_center()
	boss_mgr.step_boss(0.02, true)

	var defeated_events := []
	boss_mgr.boss_defeated.connect(func(_b: BossData) -> void:
		defeated_events.append(true)
	)

	for _i in range(7):
		_advance_to_playing(match_node)
		match_node.score_point(true)

	if not boss_mgr.is_terminated() or defeated_events.is_empty():
		push_error("Expected BossManager.terminate_encounter(true) and boss_defeated signal on winning Level 10.")
		_free_match(match_node)
		return false
	if not boss_mgr.get_active_zones().is_empty() or not is_equal_approx(ball.get_boss_zone_speed_multiplier(), 1.0):
		push_error("Match completion must clear all boss zones and restore ball modifiers.")
		_free_match(match_node)
		return false

	if boss_mgr.trigger_ability_by_id("spore_cloud"):
		push_error("BossManager must NOT execute abilities after match termination.")
		_free_match(match_node)
		return false
	boss_mgr.step_boss(10.0, true)
	if not boss_mgr.get_active_zones().is_empty():
		push_error("Stepping BossManager after match termination must not spawn zones.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_pause_resume_freezes_boss_timers() -> bool:
	var match_node := _instantiate_match()
	if match_node == null:
		return false

	var cmp_mgr := CampaignManager.new(TEST_SAVE_PATH)
	match_node.configure_campaign_level(cmp_mgr.get_world("world_01"), cmp_mgr.get_level("w1_l10"))
	_advance_to_playing(match_node)

	var boss_mgr := match_node.get_boss_manager()
	var rt := boss_mgr.get_ability_runtime("spore_cloud")
	boss_mgr.trigger_ability_by_id("spore_cloud")
	var rem_before: float = float(rt.state_timer)

	match_node.pause_match()
	match_node.step_match(3.0)
	boss_mgr.step_boss(3.0, true)
	if not is_equal_approx(rt.state_timer, rem_before) or rt.state != BossAbilityRuntime.AbilityState.TELEGRAPH:
		push_error("Pause must freeze boss ability timers.")
		_free_match(match_node)
		return false

	match_node.resume_match()
	match_node.step_match(0.5)
	if rt.state_timer >= rem_before:
		push_error("Resuming match must unfreeze boss ability timers.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_xeno_orb_level10_config_and_objectives() -> bool:
	var match_node := _instantiate_match()
	if match_node == null:
		return false

	var cmp_mgr := CampaignManager.new(TEST_SAVE_PATH)
	var world_1 := cmp_mgr.get_world("world_01")
	var l10 := cmp_mgr.get_level("w1_l10")
	match_node.configure_campaign_level(world_1, l10)

	var ai_pad := match_node.get_node_or_null("AIPaddle") as AIPaddle
	var ball := match_node.get_node_or_null("Ball") as Ball
	var hud := match_node.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var boss_lbl := hud.get_node_or_null("%BossStatusLabel") as Label
	var pu_mgr := match_node.get_power_up_manager()

	if match_node.target_score != 7 or not is_equal_approx(ai_pad.max_speed, 256.0) or not is_equal_approx(ball.starting_speed, 256.0):
		push_error("Stage 4F-1 must preserve Level 10 balance (target_score=7, ai_max_speed=256, ball_starting_speed=256).")
		_free_match(match_node)
		return false
	if pu_mgr.is_enabled():
		push_error("Level 10 must preserve default powerup_config.enabled == false.")
		_free_match(match_node)
		return false
	if not ai_pad.has_boss_visual_profile() or boss_lbl == null or not boss_lbl.visible:
		push_error("XENO-ORB visual profile and %BossStatusLabel must be active on w1_l10.")
		_free_match(match_node)
		return false

	# Verify Phase 2 transition occurs at score >= 4 without altering target_score/win-by-2 objective.
	_advance_to_playing(match_node)
	var boss_mgr := match_node.get_boss_manager()
	for _i in range(4):
		_advance_to_playing(match_node)
		match_node.score_point(true)
	if boss_mgr.get_current_phase_number() != 2:
		push_error("Expected XENO-ORB to transition to Phase 2 at max score 4.")
		_free_match(match_node)
		return false

	for _i in range(3):
		_advance_to_playing(match_node)
		match_node.score_point(true)
	var report := match_node.get_last_objective_report()
	if not bool(report.get("level_cleared", false)) or not bool(report.get("bonus_completed", false)):
		push_error("Expected Level 10 BOSS DUEL + optional win-by-2 bonus mastery to succeed on 7-0.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_quick_match_isolation_after_boss() -> bool:
	var match_node := _instantiate_match()
	if match_node == null:
		return false

	var cmp_mgr := CampaignManager.new(TEST_SAVE_PATH)
	match_node.configure_campaign_level(cmp_mgr.get_world("world_01"), cmp_mgr.get_level("w1_l10"))
	_advance_to_playing(match_node)
	var boss_mgr := match_node.get_boss_manager()
	boss_mgr.trigger_ability_by_id("spore_cloud")

	# Switch directly back to Quick Match and verify full isolation.
	match_node.configure_quick_match()
	var ai_pad := match_node.get_node_or_null("AIPaddle") as AIPaddle
	var hud := match_node.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var boss_lbl := hud.get_node_or_null("%BossStatusLabel") as Label

	if boss_mgr.is_enabled() or not boss_mgr.get_active_zones().is_empty():
		push_error("Quick Match must disable BossManager and clear all zones.")
		_free_match(match_node)
		return false
	if ai_pad.has_boss_visual_profile():
		push_error("Quick Match must clear XENO-ORB boss visual profile from AIPaddle.")
		_free_match(match_node)
		return false
	if boss_lbl != null and (boss_lbl.visible or not boss_lbl.text.is_empty()):
		push_error("Quick Match must hide and clear %BossStatusLabel.")
		_free_match(match_node)
		return false
	if match_node.opponent_name != "TRAINING BOT" or match_node.target_score != 5:
		push_error("Quick Match default opponent and target_score must remain untouched.")
		_free_match(match_node)
		return false

	# Stepping Quick Match must never re-activate boss HUD or zones.
	_advance_to_playing(match_node)
	match_node.step_match(1.0)
	if boss_mgr.is_enabled() or (boss_lbl != null and boss_lbl.visible):
		push_error("Stepping Quick Match must keep BossManager disabled and %BossStatusLabel hidden.")
		_free_match(match_node)
		return false

	# Switching from Quick Match back to Campaign Level 10 must re-initialize boss HUD cleanly.
	match_node.configure_campaign_level(cmp_mgr.get_world("world_01"), cmp_mgr.get_level("w1_l10"))
	if not boss_mgr.is_enabled() or boss_lbl == null or not boss_lbl.visible or boss_lbl.text.is_empty():
		push_error("Switching from Quick Match back to w1_l10 must re-enable BossManager and %BossStatusLabel.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_powerup_interaction_extension_points() -> bool:
	var match_node := _instantiate_match()
	if match_node == null:
		return false

	var cmp_mgr := CampaignManager.new(TEST_SAVE_PATH)
	match_node.configure_campaign_level(cmp_mgr.get_world("world_01"), cmp_mgr.get_level("w1_l10"))
	_advance_to_playing(match_node)

	var boss_mgr := match_node.get_boss_manager()
	var pu_mgr := match_node.get_power_up_manager()
	var rt := boss_mgr.get_ability_runtime("spore_cloud")

	boss_mgr.trigger_ability_by_id("spore_cloud")
	boss_mgr.step_boss(rt.data.telegraph_duration + 0.02, true)
	boss_mgr.step_boss(rt.data.cast_duration + 0.02, true)

	var rules := pu_mgr.get_boss_interaction_rules()
	var weaknesses: Array = rules.get("weakness_ids", [])
	if not weaknesses.has("energy_ball") or not weaknesses.has("speed_boost"):
		push_error("Expected Spore Cloud to expose energy_ball and speed_boost weakness rules.")
		_free_match(match_node)
		return false

	# Collecting/evaluating weakness power-up disperses active Spore Cloud via documented extension seam.
	var energy_data := PowerUpCatalog.build_all().get("energy_ball", null) as PowerUpData
	if not boss_mgr.evaluate_powerup_weakness(energy_data):
		push_error("Expected Energy Ball weakness evaluation to counter active Spore Cloud.")
		_free_match(match_node)
		return false
	if rt.state != BossAbilityRuntime.AbilityState.COOLDOWN or not boss_mgr.get_active_zones().is_empty():
		push_error("Weakness counter must disperse active zone and move ability to COOLDOWN.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true
