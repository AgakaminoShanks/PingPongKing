extends SceneTree
## Focused headless verification suite for Stage 4E Power-Up System & Special Gameplay Architecture.
## Run with: godot --headless --path . --script res://tests/test_powerups.gd

const PONG_MATCH_SCENE_PATH := "res://scenes/game/pong_match.tscn"
const TEST_SAVE_PATH := "user://test_powerups_stage4e.json"
const MatchControllerScript := preload("res://scripts/game/match_controller.gd")


func _initialize() -> void:
	_run_all_tests.call_deferred()


func _run_all_tests() -> void:
	_cleanup_save_files()
	var passed := (
		_test_catalog_and_data_contracts()
		and _test_spawning_bounds_and_collection()
		and _test_paddle_modifiers_and_restoration()
		and _test_ball_modifiers_and_restoration()
		and _test_energy_shield_deflection_and_expiry()
		and _test_stacking_refresh_and_opposing_replacement()
		and _test_pause_restart_and_end_cleanup()
		and _test_quick_match_isolation_and_level10_preservation()
		and _test_campaign_objective_compatibility()
	)
	_cleanup_save_files()
	if passed:
		print("All Stage 4E power-up tests passed.")
	quit(0 if passed else 1)


func _cleanup_save_files() -> void:
	for path in [TEST_SAVE_PATH, "%s.bak" % TEST_SAVE_PATH, "%s.tmp" % TEST_SAVE_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _instantiate_match(powerup_cfg: Dictionary = {}) -> MatchController:
	var packed := load(PONG_MATCH_SCENE_PATH) as PackedScene
	if packed == null:
		return null
	var match_node := packed.instantiate() as MatchController
	if match_node == null:
		return null
	root.add_child(match_node)
	match_node.configure_quick_match()
	if not powerup_cfg.is_empty():
		var mgr := match_node.get_power_up_manager()
		var arena := match_node.get_node_or_null("Arena") as Arena
		var p_pad := match_node.get_node_or_null("PlayerPaddle") as PlayerPaddle
		var ai_pad := match_node.get_node_or_null("AIPaddle") as AIPaddle
		var ball := match_node.get_node_or_null("Ball") as Ball
		var hud := match_node.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
		mgr.configure(arena, p_pad, ai_pad, ball, powerup_cfg, false)
		if hud != null:
			hud.set_powerups_enabled(bool(powerup_cfg.get("enabled", false)))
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


func _test_catalog_and_data_contracts() -> bool:
	var catalog := PowerUpCatalog.build_all()
	var required_ids := [
		"paddle_expansion",
		"paddle_reduction",
		"paddle_boost",
		"speed_boost",
		"slow_ball",
		"energy_shield",
		"energy_ball",
	]
	if catalog.size() != 7:
		push_error("Expected 7 initial power-up definitions, got %d." % catalog.size())
		return false

	for id_str in required_ids:
		var data := catalog.get(id_str, null) as PowerUpData
		if data == null:
			push_error("Missing required power-up definition: %s" % id_str)
			return false
		if data.display_name.is_empty() or data.short_badge.is_empty() or data.duration_seconds <= 0.0:
			push_error("Invalid metadata or duration on power-up: %s" % id_str)
			return false
		var dict_roundtrip := PowerUpData.from_dict(data.to_dict())
		if dict_roundtrip.power_up_id != data.power_up_id or not is_equal_approx(dict_roundtrip.multiplier, data.multiplier):
			push_error("PowerUpData dict serialization round-trip failed for %s." % id_str)
			return false

	var filtered := PowerUpCatalog.get_filtered(["energy_shield", "slow_ball"])
	if filtered.size() != 2:
		push_error("Expected PowerUpCatalog.get_filtered() to return 2 allowed items, got %d." % filtered.size())
		return false

	return true


func _test_spawning_bounds_and_collection() -> bool:
	var match_node := _instantiate_match({
		"enabled": true,
		"spawn_probability": 1.0,
		"spawn_cooldown": 3.0,
		"initial_delay": 1.0,
		"max_simultaneous_pickups": 2,
		"allowed_types": ["paddle_expansion", "speed_boost"],
	})
	if match_node == null:
		push_error("Failed instantiating PongMatch for spawn test.")
		return false

	var mgr := match_node.get_power_up_manager()
	var arena := match_node.get_node_or_null("Arena") as Arena
	var ball := match_node.get_node_or_null("Ball") as Ball
	_advance_to_playing(match_node)

	# Verify spawned pickups stay inside safe mid-arena bounds and respect max cap.
	for _i in range(5):
		var pickup := mgr.spawn_random_pickup()
		if pickup != null:
			var pos := pickup.global_position
			if pos.x < arena.get_left_x() + PowerUpManager.PICKUP_PADDLE_MARGIN_X or pos.x > arena.get_right_x() - PowerUpManager.PICKUP_PADDLE_MARGIN_X:
				push_error("Power-up spawned too close to paddle zone: %s" % str(pos))
				_free_match(match_node)
				return false
			if pos.y < arena.get_top_y() + PowerUpPickup.PICKUP_RADIUS or pos.y > arena.get_bottom_y() - PowerUpPickup.PICKUP_RADIUS:
				push_error("Power-up spawned outside vertical arena bounds: %s" % str(pos))
				_free_match(match_node)
				return false

	if mgr.get_active_pickups().size() > 2:
		push_error("PowerUpManager exceeded max_simultaneous_pickups == 2.")
		_free_match(match_node)
		return false

	# Deterministic collection check via ball overlap.
	mgr.clear_all()
	var collected_events := []
	mgr.power_up_collected.connect(func(d: PowerUpData, side: int) -> void:
		collected_events.append([d.power_up_id, side])
	)
	var center := arena.get_center()
	var forced := mgr.spawn_random_pickup("paddle_expansion", center)
	if forced == null:
		push_error("Expected forced pickup spawn at arena center to succeed.")
		_free_match(match_node)
		return false

	ball.global_position = center + Vector2(4.0, 0.0)
	ball.set_active(true)
	mgr.step_powerups(0.016, true)

	if collected_events.size() != 1 or str(collected_events[0][0]) != "paddle_expansion":
		push_error("Expected ball overlap to collect paddle_expansion pickup once.")
		_free_match(match_node)
		return false

	# Step past collection burst animation so node cleans up cleanly.
	mgr.step_powerups(PowerUpPickup.COLLECT_BURST_DURATION + 0.05, true)
	if not mgr.get_active_pickups().is_empty():
		push_error("Expected collected pickup node to be removed after burst animation.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_paddle_modifiers_and_restoration() -> bool:
	var match_node := _instantiate_match({"enabled": true})
	var mgr := match_node.get_power_up_manager()
	var p_pad := match_node.get_node_or_null("PlayerPaddle") as PlayerPaddle
	var ai_pad := match_node.get_node_or_null("AIPaddle") as AIPaddle
	_advance_to_playing(match_node)

	var base_player_half := p_pad.get_half_height()
	var base_ai_half := ai_pad.get_half_height()

	# 1. Paddle Expansion on Player must NOT mutate shared AI collision/visual height.
	var exp_eff := mgr.activate_power_up("paddle_expansion", -1)
	if exp_eff == null or not is_equal_approx(p_pad.get_size_multiplier(), 1.4):
		push_error("Expected paddle_expansion to apply 1.4x multiplier to collector.")
		_free_match(match_node)
		return false
	if not is_equal_approx(p_pad.get_half_height(), base_player_half * 1.4):
		push_error("Expected player paddle half-height to scale by 1.4x.")
		_free_match(match_node)
		return false
	if not is_equal_approx(ai_pad.get_size_multiplier(), 1.0) or not is_equal_approx(ai_pad.get_half_height(), base_ai_half):
		push_error("Expanding player paddle must NOT alter AI paddle size.")
		_free_match(match_node)
		return false

	# Advance past duration -> restores exact base height.
	mgr.step_powerups(exp_eff.duration_seconds + 0.1, true)
	if not is_equal_approx(p_pad.get_size_multiplier(), 1.0) or not is_equal_approx(p_pad.get_half_height(), base_player_half):
		push_error("Expected paddle_expansion expiration to restore original player paddle height.")
		_free_match(match_node)
		return false

	# 2. Paddle Reduction collected by Player targets AI (0.7x) and restores cleanly.
	var red_eff := mgr.activate_power_up("paddle_reduction", -1)
	if red_eff == null or not is_equal_approx(ai_pad.get_size_multiplier(), 0.7) or not is_equal_approx(p_pad.get_size_multiplier(), 1.0):
		push_error("Expected player-collected paddle_reduction to shrink AI paddle to 0.7x.")
		_free_match(match_node)
		return false
	mgr.step_powerups(red_eff.duration_seconds + 0.1, true)
	if not is_equal_approx(ai_pad.get_size_multiplier(), 1.0) or not is_equal_approx(ai_pad.get_half_height(), base_ai_half):
		push_error("Expected paddle_reduction expiration to restore AI paddle height.")
		_free_match(match_node)
		return false

	# 3. Paddle Boost applies 1.35x speed multiplier and restores 1.0x.
	var boost_eff := mgr.activate_power_up("paddle_boost", -1)
	if boost_eff == null or not is_equal_approx(p_pad.get_speed_multiplier(), 1.35):
		push_error("Expected paddle_boost to apply 1.35x speed multiplier.")
		_free_match(match_node)
		return false
	mgr.step_powerups(boost_eff.duration_seconds + 0.1, true)
	if not is_equal_approx(p_pad.get_speed_multiplier(), 1.0):
		push_error("Expected paddle_boost expiration to restore 1.0x speed multiplier.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_ball_modifiers_and_restoration() -> bool:
	var match_node := _instantiate_match({"enabled": true})
	var mgr := match_node.get_power_up_manager()
	var ball := match_node.get_node_or_null("Ball") as Ball
	_advance_to_playing(match_node)

	var base_speed := ball.get_base_speed()

	# 1. Speed Boost (+28%) without mutating underlying rally base speed.
	var fast_eff := mgr.activate_power_up("speed_boost", -1)
	if fast_eff == null or not is_equal_approx(ball.get_speed_multiplier(), 1.28):
		push_error("Expected speed_boost to set 1.28x ball speed multiplier.")
		_free_match(match_node)
		return false
	if not is_equal_approx(ball.get_base_speed(), base_speed) or not is_equal_approx(ball.get_effective_speed(), base_speed * 1.28):
		push_error("Expected speed_boost to scale effective speed without mutating base speed.")
		_free_match(match_node)
		return false
	mgr.step_powerups(fast_eff.duration_seconds + 0.1, true)
	if not is_equal_approx(ball.get_speed_multiplier(), 1.0) or not is_equal_approx(ball.get_effective_speed(), base_speed):
		push_error("Expected speed_boost expiration to restore exact base ball speed.")
		_free_match(match_node)
		return false

	# 2. Slow Ball (-24%) and restoration.
	var slow_eff := mgr.activate_power_up("slow_ball", 1)
	if slow_eff == null or not is_equal_approx(ball.get_speed_multiplier(), 0.76):
		push_error("Expected slow_ball to set 0.76x ball speed multiplier.")
		_free_match(match_node)
		return false
	mgr.step_powerups(slow_eff.duration_seconds + 0.1, true)
	if not is_equal_approx(ball.get_speed_multiplier(), 1.0):
		push_error("Expected slow_ball expiration to restore 1.0x ball speed.")
		_free_match(match_node)
		return false

	# 3. Energy Ball enables plasma mode and cleans up on expiration.
	var energy_eff := mgr.activate_power_up("energy_ball", -1)
	if energy_eff == null or not ball.is_energy_ball_enabled() or not is_equal_approx(ball.get_speed_multiplier(), 1.15):
		push_error("Expected energy_ball to enable plasma mode and 1.15x speed boost.")
		_free_match(match_node)
		return false
	mgr.step_powerups(energy_eff.duration_seconds + 0.1, true)
	if ball.is_energy_ball_enabled() or not is_equal_approx(ball.get_speed_multiplier(), 1.0):
		push_error("Expected energy_ball expiration to disable plasma mode and restore 1.0x speed.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_energy_shield_deflection_and_expiry() -> bool:
	var match_node := _instantiate_match({"enabled": true})
	var mgr := match_node.get_power_up_manager()
	var arena := match_node.get_node_or_null("Arena") as Arena
	var ball := match_node.get_node_or_null("Ball") as Ball
	_advance_to_playing(match_node)

	# 1. Active shield on Player side blocks 1 incoming left-goal shot and prevents AI point.
	var shield_eff := mgr.activate_power_up("energy_shield", -1)
	if shield_eff == null or not mgr.has_active_shield(-1):
		push_error("Expected energy_shield activation to grant active shield on player side.")
		_free_match(match_node)
		return false

	var deflect_events := []
	mgr.shield_deflected.connect(func(side: int) -> void:
		deflect_events.append(side)
	)

	ball.global_position = Vector2(arena.get_left_x() + 2.0, arena.get_center().y)
	ball._direction = Vector2(-1.0, 0.1).normalized()
	ball.set_active(true)
	match_node.step_match(0.016)

	if deflect_events.size() != 1 or int(deflect_events[0]) != -1:
		push_error("Expected player Energy Shield to deflect ball approaching left goal.")
		_free_match(match_node)
		return false
	if mgr.has_active_shield(-1):
		push_error("Expected 1-hit Energy Shield to be consumed after deflecting shot.")
		_free_match(match_node)
		return false
	if ball.get_direction().x <= 0.0 or match_node.ai_score != 0:
		push_error("Expected shield deflection to reverse ball toward AI and award 0 points to AI.")
		_free_match(match_node)
		return false

	# 2. Unused Energy Shield also expires automatically after duration.
	var timed_shield := mgr.activate_power_up("energy_shield", 1)
	if not mgr.has_active_shield(1):
		push_error("Expected AI Energy Shield to activate.")
		_free_match(match_node)
		return false
	mgr.step_powerups(timed_shield.duration_seconds + 0.1, true)
	if mgr.has_active_shield(1):
		push_error("Expected unused Energy Shield to expire after configured duration.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_stacking_refresh_and_opposing_replacement() -> bool:
	var match_node := _instantiate_match({"enabled": true})
	var mgr := match_node.get_power_up_manager()
	var p_pad := match_node.get_node_or_null("PlayerPaddle") as PlayerPaddle
	var ball := match_node.get_node_or_null("Ball") as Ball
	_advance_to_playing(match_node)

	# 1. Duplicate collection refreshes duration without compounding multiplier.
	var first := mgr.activate_power_up("paddle_expansion", -1)
	mgr.step_powerups(3.0, true)
	var second := mgr.activate_power_up("paddle_expansion", -1)
	if first != second or mgr.get_active_effects().size() != 1:
		push_error("Collecting duplicate paddle_expansion must refresh existing effect instead of stacking.")
		_free_match(match_node)
		return false
	if not is_equal_approx(p_pad.get_size_multiplier(), 1.4) or not is_equal_approx(second.remaining_seconds, second.duration_seconds):
		push_error("Refreshing paddle_expansion must keep 1.4x multiplier and reset duration.")
		_free_match(match_node)
		return false

	# 2. Opposing paddle size (AI collects paddle_reduction targeting player) cancels player expansion.
	mgr.activate_power_up("paddle_reduction", 1)
	if not is_equal_approx(p_pad.get_size_multiplier(), 0.7) or mgr.get_active_effects().size() != 1:
		push_error("Opposing paddle_reduction must cancel active paddle_expansion cleanly.")
		_free_match(match_node)
		return false

	# 3. Opposing ball speed (speed_boost vs slow_ball) replaces instead of compounding.
	mgr.activate_power_up("speed_boost", -1)
	mgr.activate_power_up("slow_ball", 1)
	if not is_equal_approx(ball.get_speed_multiplier(), 0.76):
		push_error("Opposing slow_ball must cancel speed_boost and apply clean 0.76x multiplier.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_pause_restart_and_end_cleanup() -> bool:
	var match_node := _instantiate_match({
		"enabled": true,
		"spawn_probability": 1.0,
		"spawn_cooldown": 1.0,
		"initial_delay": 0.5,
		"max_simultaneous_pickups": 1,
	})
	var mgr := match_node.get_power_up_manager()
	var p_pad := match_node.get_node_or_null("PlayerPaddle") as PlayerPaddle
	var ball := match_node.get_node_or_null("Ball") as Ball
	var hud := match_node.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var pu_hud_lbl := hud.get_node_or_null("%PowerUpHudLabel") as Label

	_advance_to_playing(match_node)
	var eff := mgr.activate_power_up("paddle_expansion", -1)
	mgr.activate_power_up("energy_ball", -1)
	mgr.spawn_random_pickup("slow_ball")

	if pu_hud_lbl == null or not pu_hud_lbl.visible:
		push_error("Expected %PowerUpHudLabel visible when power-up effects are active.")
		_free_match(match_node)
		return false

	# Pause freezes effect countdowns cleanly.
	var rem_before_pause := eff.remaining_seconds
	match_node.pause_match()
	match_node.step_match(5.0)
	if not is_equal_approx(eff.remaining_seconds, rem_before_pause):
		push_error("Paused match must not expire active power-up durations.")
		_free_match(match_node)
		return false
	match_node.resume_match()

	# Restart clears active pickups & restores paddle/ball modifiers cleanly.
	match_node.start_new_match()
	if not mgr.get_active_pickups().is_empty() or not mgr.get_active_effects().is_empty():
		push_error("Match restart must clear all pickups and active power-up effects.")
		_free_match(match_node)
		return false
	if not is_equal_approx(p_pad.get_size_multiplier(), 1.0) or ball.is_energy_ball_enabled() or pu_hud_lbl.visible:
		push_error("Match restart must restore paddle/ball multipliers and clear power-up HUD.")
		_free_match(match_node)
		return false

	# Match completion also performs full cleanup.
	_advance_to_playing(match_node)
	mgr.activate_power_up("speed_boost", -1)
	mgr.spawn_random_pickup("energy_shield")
	for _p in range(match_node.target_score):
		_advance_to_playing(match_node)
		match_node.score_point(true)

	if not mgr.get_active_pickups().is_empty() or not mgr.get_active_effects().is_empty():
		push_error("Match end must clear all pickups and active power-up effects.")
		_free_match(match_node)
		return false
	if not is_equal_approx(ball.get_speed_multiplier(), 1.0) or pu_hud_lbl.visible:
		push_error("Match end must restore ball speed multiplier and hide power-up HUD.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_quick_match_isolation_and_level10_preservation() -> bool:
	var match_node := _instantiate_match()
	var mgr := match_node.get_power_up_manager()
	var hud := match_node.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var pu_hud_lbl := hud.get_node_or_null("%PowerUpHudLabel") as Label

	if mgr.is_enabled() or mgr.visible or (pu_hud_lbl != null and pu_hud_lbl.visible):
		push_error("Quick Match must leave power-ups disabled and power-up HUD hidden.")
		_free_match(match_node)
		return false

	_advance_to_playing(match_node)
	for _step in range(120):
		match_node.step_match(0.1)
	if not mgr.get_active_pickups().is_empty() or not mgr.get_active_effects().is_empty():
		push_error("Quick Match must never spawn or activate power-ups during gameplay.")
		_free_match(match_node)
		return false

	# Verify Level 10 boss defaults & preservation in CampaignCatalog.
	var campaign_mgr := CampaignManager.new(TEST_SAVE_PATH)
	var world_1 := campaign_mgr.get_world("world_01")
	var l10 := campaign_mgr.get_level("w1_l10")
	var l3 := campaign_mgr.get_level("w1_l03")
	if l10 == null or l3 == null:
		push_error("Missing w1_l10 or w1_l03 in CampaignManager.")
		_free_match(match_node)
		return false
	if l10.is_powerups_enabled():
		push_error("Level 10 (THE XENO OVERLORD) must keep power-ups disabled by default.")
		_free_match(match_node)
		return false
	if not l3.is_powerups_enabled():
		push_error("Expected w1_l03 to enable curated Stage 4E power-ups.")
		_free_match(match_node)
		return false

	match_node.configure_campaign_level(world_1, l10)
	var l10_cfg := l10.get_gameplay_config()
	if mgr.is_enabled() or match_node.target_score != 7 or not is_equal_approx(float(l10_cfg["ai_max_speed"]), 256.0):
		push_error("Level 10 boss encounter tuning or default power-up isolation was altered.")
		_free_match(match_node)
		return false

	# Quick Match remains isolated even after loading a power-up campaign level.
	match_node.configure_campaign_level(world_1, l3)
	if not mgr.is_enabled():
		push_error("Expected w1_l03 match to enable PowerUpManager.")
		_free_match(match_node)
		return false
	match_node.configure_quick_match()
	if mgr.is_enabled() or not mgr.get_active_effects().is_empty():
		push_error("Switching from power-up campaign level back to Quick Match leaked power-ups.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_campaign_objective_compatibility() -> bool:
	var match_node := _instantiate_match()
	var campaign_mgr := CampaignManager.new(TEST_SAVE_PATH)
	var world_1 := campaign_mgr.get_world("world_01")
	var l5 := campaign_mgr.get_level("w1_l05") # Clean Victory (max AI 2) + power-ups enabled

	match_node.configure_campaign_level(world_1, l5)
	var mgr := match_node.get_power_up_manager()
	if not mgr.is_enabled():
		push_error("Expected w1_l05 to enable PowerUpManager.")
		_free_match(match_node)
		return false

	_advance_to_playing(match_node)
	mgr.activate_power_up("paddle_expansion", -1)
	mgr.activate_power_up("energy_shield", -1)

	# Even with active power-ups, letting AI exceed Clean Victory cap (3 pts) must still fail objective.
	for _a in range(3):
		_advance_to_playing(match_node)
		match_node.score_point(false)

	var report := match_node.get_last_objective_report()
	if bool(report.get("level_cleared", true)):
		push_error("Power-ups must never bypass Clean Victory objective cap.")
		_free_match(match_node)
		return false

	# Clean 5-2 victory with power-ups clears objective properly.
	match_node.start_new_match()
	_advance_to_playing(match_node)
	mgr.activate_power_up("slow_ball", -1)
	for _a in range(2):
		_advance_to_playing(match_node)
		match_node.score_point(false)
	for _p in range(5):
		_advance_to_playing(match_node)
		match_node.score_point(true)

	var ok_report := match_node.get_last_objective_report()
	if not bool(ok_report.get("level_cleared", false)):
		push_error("Expected 5-2 victory with active power-ups on w1_l05 to clear objective.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true
