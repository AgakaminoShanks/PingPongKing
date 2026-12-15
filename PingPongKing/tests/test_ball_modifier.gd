extends SceneTree
## Focused headless verification suite for Stage 4F-2:
## Reusable Ball Modifier Architecture + VOLTBERUS: ELECTRIC RAIL.
## Run with: godot --headless --path . --script res://tests/test_ball_modifier.gd

const PONG_MATCH_SCENE_PATH := "res://scenes/game/pong_match.tscn"
const TEST_SAVE_PATH := "user://test_ball_modifier_stage4f2.json"
const MatchControllerScript := preload("res://scripts/game/match_controller.gd")


func _initialize() -> void:
	_run_all_tests.call_deferred()


func _run_all_tests() -> void:
	_cleanup_save_files()
	var passed := (
		_test_voltberus_and_electric_rail_data_contracts()
		and _test_configurable_rail_placement_and_five_stage_lifecycle()
		and _test_bidirectional_and_high_speed_segment_crossing()
		and _test_speed_ceiling_and_expiration_restoration()
		and _test_grounded_return_counter_vs_non_grounded_return()
		and _test_powerup_and_zone_composition()
		and _test_pause_restart_termination_and_reduced_effects()
		and _test_xeno_orb_and_quick_match_isolation()
	)
	_cleanup_save_files()
	if passed:
		print("All Stage 4F-2 Ball Modifier & Electric Rail tests passed.")
	quit(0 if passed else 1)


func _cleanup_save_files() -> void:
	for path in [TEST_SAVE_PATH, "%s.bak" % TEST_SAVE_PATH, "%s.tmp" % TEST_SAVE_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _instantiate_voltberus_match() -> MatchController:
	var packed := load(PONG_MATCH_SCENE_PATH) as PackedScene
	if packed == null:
		return null
	var match_node := packed.instantiate() as MatchController
	if match_node == null:
		return null
	root.add_child(match_node)

	var test_world := CampaignWorldData.new()
	test_world.world_id = "world_02"
	test_world.world_name = "The Power Plant"
	test_world.theme_id = WorldThemeCatalog.QUICK_MATCH_THEME_ID

	var test_level := CampaignLevelData.new()
	test_level.level_id = "w2_l10"
	test_level.world_id = "world_02"
	test_level.world_order = 2
	test_level.level_number = 10
	test_level.level_name = "Power Core"
	test_level.boss_id = "voltberus"
	test_level.target_score = 7
	test_level.opponent_config = {
		"name": "VOLTBERUS",
		"ai_max_speed": 256.0,
		"ai_reaction_smoothing": 12.0,
		"ai_dead_zone": 6.5,
		"ball_starting_speed": 256.0,
		"ball_speed_increment": 16.0,
	}
	test_level.powerup_config = {"enabled": false}

	match_node.configure_campaign_level(test_world, test_level)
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


func _test_voltberus_and_electric_rail_data_contracts() -> bool:
	var volt := BossCatalog.get_boss("voltberus")
	if volt == null or volt.display_name != "VOLTBERUS" or volt.subtitle != "THREE-HEADED ELECTRIC GUARDIAN":
		push_error("Expected VOLTBERUS boss identity in BossCatalog.")
		return false
	if volt.world_id != "world_02" or volt.level_id != "w2_l10":
		push_error("Expected VOLTBERUS linked to world_02 / w2_l10.")
		return false

	var by_level := BossCatalog.get_boss_for_level("w2_l10")
	if by_level == null or by_level.boss_id != "voltberus":
		push_error("Expected BossCatalog.get_boss_for_level('w2_l10') to return voltberus.")
		return false

	var rail := volt.get_ability_by_id("electric_rail")
	if rail == null or rail.category != BossAbilityData.AbilityCategory.BALL_MODIFIER:
		push_error("Expected electric_rail ability in BALL_MODIFIER category.")
		return false
	if not is_equal_approx(rail.telegraph_duration, 0.7) or not is_equal_approx(rail.cooldown_duration, 10.0):
		push_error("Expected electric_rail telegraph ~0.7s and cooldown ~10.0s.")
		return false
	if not is_equal_approx(float(rail.effect_params.get("ball_speed_multiplier", 0.0)), 2.0):
		push_error("Expected electric_rail ball_speed_multiplier == 2.0.")
		return false
	if rail.counter_type != "grounded_return":
		push_error("Expected electric_rail counter_type == 'grounded_return'.")
		return false

	var roundtrip := BossData.from_dict(volt.to_dict())
	var rt_rail := roundtrip.get_ability_by_id("electric_rail")
	if rt_rail == null or rt_rail.category != BossAbilityData.AbilityCategory.BALL_MODIFIER:
		push_error("BossData serialization round-trip failed for VOLTBERUS / electric_rail.")
		return false

	# Verify World 2 is registered (Stage 4F-5A) while w2_l10 remains planned until Stage 4F-6.
	var cmp_mgr := CampaignManager.new(TEST_SAVE_PATH)
	var world_2 := cmp_mgr.get_world("world_02")
	var w2_l10 := cmp_mgr.get_level("w2_l10")
	if world_2 == null or world_2.is_placeholder or w2_l10 == null or not w2_l10.is_placeholder or w2_l10.boss_id != "voltberus":
		push_error("Expected World 2 active with w2_l10 (VOLTBERUS) still planned until Stage 4F-6.")
		return false

	return true


func _test_configurable_rail_placement_and_five_stage_lifecycle() -> bool:
	var match_node := _instantiate_voltberus_match()
	if match_node == null:
		push_error("Failed instantiating PongMatch for Voltberus lifecycle test.")
		return false

	_advance_to_playing(match_node)
	var boss_mgr := match_node.get_boss_manager()
	var arena := match_node.get_node_or_null("Arena") as Arena
	var ball := match_node.get_node_or_null("Ball") as Ball
	var rt := boss_mgr.get_ability_runtime("electric_rail")
	if rt == null:
		push_error("Missing electric_rail runtime on Voltberus BossManager.")
		_free_match(match_node)
		return false

	# Keep ball stationary away from rail so it expires naturally through full 5-stage loop.
	ball.set_active(false)

	var observed_states: Array[int] = []
	boss_mgr.ability_state_changed.connect(func(_id: String, new_state: int, _info: Dictionary) -> void:
		if observed_states.is_empty() or observed_states[observed_states.size() - 1] != new_state:
			observed_states.append(new_state)
	)

	if not boss_mgr.trigger_ability_by_id("electric_rail"):
		push_error("Failed triggering electric_rail from IDLE.")
		_free_match(match_node)
		return false

	var mods := boss_mgr.get_active_ball_modifiers()
	if mods.size() != 1 or not mods[0].visible or not mods[0].is_telegraph_visible() or mods[0].is_active_modifier():
		push_error("Electric Rail must be visible in telegraph state and NOT active yet during TELEGRAPH.")
		_free_match(match_node)
		return false

	# Configurable placement must NOT hardcode center when rel_x_options starts at 0.60.
	var expected_first_x := arena.get_playfield_rect().position.x + arena.get_playfield_rect().size.x * 0.60
	if not is_equal_approx(mods[0].get_rail_x(), expected_first_x):
		push_error("Expected configurable electric_rail X=%f (rel_x 0.60), got %f." % [expected_first_x, mods[0].get_rail_x()])
		_free_match(match_node)
		return false

	boss_mgr.step_boss(rt.data.telegraph_duration + 0.02, true)
	if rt.state != BossAbilityRuntime.AbilityState.CAST or mods[0].is_active_modifier():
		push_error("Expected CAST transition before rail becomes active.")
		_free_match(match_node)
		return false

	boss_mgr.step_boss(rt.data.cast_duration + 0.02, true)
	if rt.state != BossAbilityRuntime.AbilityState.ACTIVE or not mods[0].is_active_modifier():
		push_error("Expected ACTIVE electric_rail gate after CAST duration.")
		_free_match(match_node)
		return false

	boss_mgr.step_boss(rt.data.active_duration + 0.05, true)
	if rt.state != BossAbilityRuntime.AbilityState.COOLDOWN or not boss_mgr.get_active_ball_modifiers().is_empty():
		push_error("Expected ACTIVE expiration to transition to COOLDOWN and remove rail.")
		_free_match(match_node)
		return false

	boss_mgr.step_boss(rt.data.cooldown_duration + 0.05, true)
	if rt.state != BossAbilityRuntime.AbilityState.IDLE:
		push_error("Expected return to IDLE after 10s COOLDOWN.")
		_free_match(match_node)
		return false

	for s in [
		BossAbilityRuntime.AbilityState.TELEGRAPH,
		BossAbilityRuntime.AbilityState.CAST,
		BossAbilityRuntime.AbilityState.ACTIVE,
		BossAbilityRuntime.AbilityState.COOLDOWN,
		BossAbilityRuntime.AbilityState.IDLE,
	]:
		if not observed_states.has(s):
			push_error("Missing state %d in Electric Rail lifecycle %s." % [s, str(observed_states)])
			_free_match(match_node)
			return false

	_free_match(match_node)
	return true


func _test_bidirectional_and_high_speed_segment_crossing() -> bool:
	var match_node := _instantiate_voltberus_match()
	if match_node == null:
		return false

	_advance_to_playing(match_node)
	var boss_mgr := match_node.get_boss_manager()
	var arena := match_node.get_node_or_null("Arena") as Arena
	var ball := match_node.get_node_or_null("Ball") as Ball
	var rt := boss_mgr.get_ability_runtime("electric_rail")

	var buff_counts := {"activated": 0}
	var seen_activation_ids: Array[int] = []
	boss_mgr.ball_modifier_applied.connect(func(_ab: BossAbilityData, _mult: float, _dur: float) -> void:
		buff_counts["activated"] = int(buff_counts["activated"]) + 1
	)
	boss_mgr.ability_state_changed.connect(func(_id: String, _st: int, info: Dictionary) -> void:
		if bool(info.get("modifier_buff_active", false)):
			var act_id: int = int(info.get("activation_id", 0))
			if not seen_activation_ids.has(act_id):
				seen_activation_ids.append(act_id)
	)

	# 1. Left-to-right high-speed crossing (single jump from x=120 to x=280 over rail at x=200).
	var rail_x := 200.0
	var base_speed := ball.get_base_speed()
	ball.global_position = Vector2(120.0, arena.get_center().y)
	ball.set_direction(Vector2(1.0, 0.35)) # > 12 deg -> non-grounded
	ball.set_active(true)

	boss_mgr.trigger_ability_by_id("electric_rail", Vector2(rail_x, arena.get_center().y))
	boss_mgr.step_boss(rt.data.telegraph_duration + 0.02, true)
	boss_mgr.step_boss(rt.data.cast_duration + 0.02, true)

	var active_mods := boss_mgr.get_active_ball_modifiers()
	if active_mods.size() != 1:
		push_error("Expected 1 active Electric Rail before crossing.")
		_free_match(match_node)
		return false
	var first_rail := active_mods[0]

	# High-speed teleport across rail without landing on rail_x.
	ball.global_position = Vector2(280.0, arena.get_center().y + 18.0)
	boss_mgr.step_boss(0.016, true)

	if int(buff_counts["activated"]) != 1 or seen_activation_ids.size() != 1 or not is_equal_approx(ball.get_boss_ball_speed_multiplier(), 2.0):
		push_error("Expected left-to-right high-speed segment crossing to apply 2.0x speed multiplier once.")
		_free_match(match_node)
		return false
	if not first_rail.is_consumed() or first_rail.visible or first_rail.check_segment_crossing(Vector2(120.0, arena.get_center().y), Vector2(280.0, arena.get_center().y), ball.ball_radius):
		push_error("Consumed Electric Rail reference must be immediately invalidated before deferred deletion.")
		_free_match(match_node)
		return false
	if not boss_mgr.get_active_ball_modifiers().is_empty():
		push_error("Expected Electric Rail to be consumed/despawned after crossing.")
		_free_match(match_node)
		return false

	# Re-crossing the same x position (and repeated idempotent application for the same activation_id) must NOT reactivate or compound.
	var prev_count := int(buff_counts["activated"])
	ball.global_position = Vector2(120.0, arena.get_center().y)
	boss_mgr.step_boss(0.016, true)
	ball.set_boss_ball_modifier(2.0, "electric_rail", Color(1.0, 0.88, 0.16, 1.0), true, rt.activation_id)
	if int(buff_counts["activated"]) != prev_count or seen_activation_ids.size() != 1 or not is_equal_approx(ball.get_boss_ball_speed_multiplier(), 2.0):
		push_error("Re-crossing consumed Electric Rail must not re-trigger or compound multiplier.")
		_free_match(match_node)
		return false

	# Buff stays 2.0x until intended expiration, then restores exact baseline speed.
	boss_mgr.step_boss(1.5, true)
	if not is_equal_approx(ball.get_boss_ball_speed_multiplier(), 2.0):
		push_error("Electric Rail multiplier must remain 2.0x until expiration.")
		_free_match(match_node)
		return false
	boss_mgr.step_boss(2.2, true)
	if not is_equal_approx(ball.get_boss_ball_speed_multiplier(), 1.0) or not is_equal_approx(ball.get_effective_speed(), base_speed):
		push_error("Expected Electric Rail expiration to restore baseline ball speed.")
		_free_match(match_node)
		return false

	# Clear cooldown for legitimate second Electric Rail activation (direction 2: right-to-left).
	boss_mgr.step_boss(rt.data.cooldown_duration + 0.1, true)

	# 2. Right-to-left crossing via Ball._physics_process high-speed motion.
	ball.global_position = Vector2(245.0, arena.get_center().y)
	ball.set_direction(Vector2(-1.0, -0.45)) # ~24 deg -> non-grounded
	ball.set_active(true)

	boss_mgr.trigger_ability_by_id("electric_rail", Vector2(rail_x, arena.get_center().y))
	boss_mgr.step_boss(rt.data.telegraph_duration + 0.02, true)
	boss_mgr.step_boss(rt.data.cast_duration + 0.02, true)

	# Move rapidly right-to-left through physics steps across x=200.
	for _step in range(12):
		ball._physics_process(0.03)
		boss_mgr.step_boss(0.03, true)
		if is_equal_approx(ball.get_boss_ball_speed_multiplier(), 2.0):
			break

	if int(buff_counts["activated"]) != 2 or seen_activation_ids.size() != 2 or not is_equal_approx(ball.get_boss_ball_speed_multiplier(), 2.0):
		push_error("Expected fresh right-to-left Electric Rail crossing after cooldown to activate cleanly once.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_speed_ceiling_and_expiration_restoration() -> bool:
	var match_node := _instantiate_voltberus_match()
	if match_node == null:
		return false

	_advance_to_playing(match_node)
	var boss_mgr := match_node.get_boss_manager()
	var arena := match_node.get_node_or_null("Arena") as Arena
	var ball := match_node.get_node_or_null("Ball") as Ball
	var rt := boss_mgr.get_ability_runtime("electric_rail")

	var base_speed := ball.get_base_speed() # 256.0
	if not is_equal_approx(base_speed, 256.0):
		push_error("Expected Voltberus starting speed 256.0, got %f." % base_speed)
		_free_match(match_node)
		return false

	# Place ball at x=120, trigger rail at x=200, cross to x=260.
	ball.global_position = Vector2(120.0, arena.get_center().y)
	ball.set_direction(Vector2(1.0, 0.5))
	ball.set_active(true)

	boss_mgr.trigger_ability_by_id("electric_rail", Vector2(200.0, arena.get_center().y))
	boss_mgr.step_boss(rt.data.telegraph_duration + 0.02, true)
	boss_mgr.step_boss(rt.data.cast_duration + 0.02, true)

	ball.global_position = Vector2(260.0, arena.get_center().y)
	boss_mgr.step_boss(0.016, true)

	# Full 2x (512.0 > default max_speed 420.0) must NOT be silently clipped to 420.0.
	if not is_equal_approx(ball.get_effective_speed(), 512.0) or not is_equal_approx(ball.velocity.length(), 512.0):
		push_error("Expected full 2x Electric Rail speed 512.0 with synchronized velocity, got %f." % ball.get_effective_speed())
		_free_match(match_node)
		return false
	if not is_equal_approx(ball.get_base_speed(), base_speed):
		push_error("Electric Rail must never mutate underlying ball base speed.")
		_free_match(match_node)
		return false

	# Verify documented boss-boost ceiling clamps extreme stacked speeds safely & transparently.
	ball._current_speed = ball.max_speed # 420.0
	ball.set_speed_multiplier(1.45)
	var expected_ceiling := ball.max_speed * ball.BOSS_SPEED_CEILING_MULTIPLIER
	if not is_equal_approx(ball.get_effective_speed(), expected_ceiling) or not ball.is_boss_ball_speed_ceiling_reached():
		push_error("Expected documented boss-boost ceiling %f to clamp extreme combined speeds cleanly." % expected_ceiling)
		_free_match(match_node)
		return false

	# Restore normal powerup/base speed and verify modifier expiration restores exact base speed.
	ball.set_speed_multiplier(1.0)
	ball._current_speed = base_speed
	boss_mgr.step_boss(3.6, true)
	if not is_equal_approx(ball.get_boss_ball_speed_multiplier(), 1.0) or not is_equal_approx(ball.get_effective_speed(), base_speed):
		push_error("Expected Electric Rail modifier expiration to restore exact base speed 256.0, got %f." % ball.get_effective_speed())
		_free_match(match_node)
		return false
	if not is_equal_approx(ball.velocity.length(), base_speed):
		push_error("Ball velocity length must synchronize immediately on modifier expiration.")
		_free_match(match_node)
		return false
	if rt.state != BossAbilityRuntime.AbilityState.COOLDOWN:
		push_error("Expected Electric Rail to enter COOLDOWN after modifier buff expires.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_grounded_return_counter_vs_non_grounded_return() -> bool:
	var match_node := _instantiate_voltberus_match()
	if match_node == null:
		return false

	_advance_to_playing(match_node)
	var boss_mgr := match_node.get_boss_manager()
	var arena := match_node.get_node_or_null("Arena") as Arena
	var ball := match_node.get_node_or_null("Ball") as Ball
	var hud := match_node.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var boss_lbl := hud.get_node_or_null("%BossStatusLabel") as Label
	var rt := boss_mgr.get_ability_runtime("electric_rail")

	var counter_state := {"count": 0}
	boss_mgr.ability_countered.connect(func(ab: BossAbilityData) -> void:
		if ab != null and ab.ability_id == "electric_rail":
			counter_state["count"] = int(counter_state["count"]) + 1
	)

	# 1. Grounded return (flat angle ~5 deg <= 12 deg) from player paddle discharges rail with ZERO speed boost.
	ball.global_position = Vector2(100.0, arena.get_center().y)
	ball.set_direction(Vector2(cos(deg_to_rad(5.0)), sin(deg_to_rad(5.0))))
	ball.set_active(true)

	boss_mgr.trigger_ability_by_id("electric_rail", Vector2(200.0, arena.get_center().y))
	boss_mgr.step_boss(rt.data.telegraph_duration + 0.02, true)
	boss_mgr.step_boss(rt.data.cast_duration + 0.02, true)

	boss_mgr.on_paddle_bounced(-1)
	if not ball.is_grounded_return() or not boss_mgr.is_ball_grounded_for_counter():
		push_error("Expected flat player return (5 deg) to mark ball as grounded.")
		_free_match(match_node)
		return false

	ball.global_position = Vector2(260.0, arena.get_center().y + 12.0)
	boss_mgr.step_boss(0.016, true)

	if int(counter_state["count"]) != 1 or rt.state != BossAbilityRuntime.AbilityState.COOLDOWN or not rt.was_countered:
		push_error("Expected grounded return crossing to discharge Electric Rail and enter COOLDOWN.")
		_free_match(match_node)
		return false
	if not is_equal_approx(ball.get_boss_ball_speed_multiplier(), 1.0) or not boss_mgr.get_active_ball_modifiers().is_empty():
		push_error("Grounded discharge must remove rail without applying 2x speed boost.")
		_free_match(match_node)
		return false
	if boss_lbl == null or not boss_lbl.text.contains("DISCHARGED"):
		push_error("Expected HUD status label to reflect Electric Rail DISCHARGED feedback.")
		_free_match(match_node)
		return false

	# Wait out cooldown for non-grounded return test.
	boss_mgr.step_boss(rt.data.cooldown_duration + 0.1, true)

	# 2. Steep player return (~32 deg > 12 deg) must NOT falsely discharge rail -> applies 2x boost!
	ball.global_position = Vector2(100.0, arena.get_center().y)
	ball.set_direction(Vector2(cos(deg_to_rad(32.0)), sin(deg_to_rad(32.0))))
	ball.set_active(true)

	boss_mgr.trigger_ability_by_id("electric_rail", Vector2(200.0, arena.get_center().y))
	boss_mgr.step_boss(rt.data.telegraph_duration + 0.02, true)
	boss_mgr.step_boss(rt.data.cast_duration + 0.02, true)

	boss_mgr.on_paddle_bounced(-1)
	if ball.is_grounded_return() or boss_mgr.is_ball_grounded_for_counter():
		push_error("Steep player return (32 deg) must NOT be marked as grounded.")
		_free_match(match_node)
		return false

	ball.global_position = Vector2(260.0, arena.get_center().y + 40.0)
	boss_mgr.step_boss(0.016, true)

	if int(counter_state["count"]) != 1 or not is_equal_approx(ball.get_boss_ball_speed_multiplier(), 2.0):
		push_error("Non-grounded return must NOT discharge Electric Rail and must receive 2x speed boost.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_powerup_and_zone_composition() -> bool:
	var match_node := _instantiate_voltberus_match()
	if match_node == null:
		return false

	_advance_to_playing(match_node)
	var boss_mgr := match_node.get_boss_manager()
	var pu_mgr := match_node.get_power_up_manager()
	var arena := match_node.get_node_or_null("Arena") as Arena
	var ball := match_node.get_node_or_null("Ball") as Ball
	var rt := boss_mgr.get_ability_runtime("electric_rail")

	# Enable power-ups for composition test (256 * 1.28 * 2.0 = 655.36, within safe ceiling).
	var p_pad := match_node.get_node_or_null("PlayerPaddle") as PlayerPaddle
	var ai_pad := match_node.get_node_or_null("AIPaddle") as AIPaddle
	pu_mgr.configure(arena, p_pad, ai_pad, ball, {"enabled": true}, false)
	pu_mgr.activate_power_up("speed_boost", -1) # 1.28x

	ball.global_position = Vector2(120.0, arena.get_center().y)
	ball.set_direction(Vector2(1.0, 0.5))
	ball.set_active(true)

	boss_mgr.trigger_ability_by_id("electric_rail", Vector2(200.0, arena.get_center().y))
	boss_mgr.step_boss(rt.data.telegraph_duration + 0.02, true)
	boss_mgr.step_boss(rt.data.cast_duration + 0.02, true)
	ball.global_position = Vector2(260.0, arena.get_center().y)
	boss_mgr.step_boss(0.016, true)

	# Verify both power-up (1.28x) and boss ball modifier (2.0x) compose cleanly.
	var expected_composed := 256.0 * 1.28 * 2.0
	if not is_equal_approx(ball.get_speed_multiplier(), 1.28) or not is_equal_approx(ball.get_effective_speed(), expected_composed):
		push_error("Expected speed_boost (1.28x) and Electric Rail (2.0x) to compose to %f, got %f." % [expected_composed, ball.get_effective_speed()])
		_free_match(match_node)
		return false

	# Verify Zone/Terrain (0.72x) also composes cleanly alongside Ball Modifier (2.0x) without overwriting!
	ball.set_boss_zone_speed_multiplier(0.72)
	var expected_all := 256.0 * 1.28 * 0.72 * 2.0
	if not is_equal_approx(ball.get_effective_speed(), expected_all):
		push_error("Expected PowerUp + Zone + Ball Modifier to compose to %f, got %f." % [expected_all, ball.get_effective_speed()])
		_free_match(match_node)
		return false

	# Resetting Zone restores PowerUp * Ball Modifier; expiring Ball Modifier restores PowerUp * Zone.
	ball.set_boss_zone_speed_multiplier(1.0)
	if not is_equal_approx(ball.get_effective_speed(), expected_composed):
		push_error("Resetting Zone multiplier must not overwrite Ball Modifier or PowerUp channels.")
		_free_match(match_node)
		return false

	boss_mgr.step_boss(3.6, true)
	if not is_equal_approx(ball.get_speed_multiplier(), 1.28) or not is_equal_approx(ball.get_effective_speed(), 256.0 * 1.28):
		push_error("Expiring Electric Rail must preserve active PowerUp speed_boost (1.28x).")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_pause_restart_termination_and_reduced_effects() -> bool:
	var match_node := _instantiate_voltberus_match()
	if match_node == null:
		return false

	_advance_to_playing(match_node)
	var boss_mgr := match_node.get_boss_manager()
	var arena := match_node.get_node_or_null("Arena") as Arena
	var ball := match_node.get_node_or_null("Ball") as Ball
	var rt := boss_mgr.get_ability_runtime("electric_rail")

	# 1. Pause/Resume freezes active rail modifier timer cleanly.
	ball.global_position = Vector2(120.0, arena.get_center().y)
	ball.set_direction(Vector2(1.0, 0.45))
	ball.set_active(true)
	boss_mgr.trigger_ability_by_id("electric_rail", Vector2(200.0, arena.get_center().y))
	boss_mgr.step_boss(rt.data.telegraph_duration + 0.02, true)
	boss_mgr.step_boss(rt.data.cast_duration + 0.02, true)
	ball.global_position = Vector2(260.0, arena.get_center().y)
	boss_mgr.step_boss(0.016, true)

	var rem_before_pause: float = float(rt.state_timer)
	match_node.pause_match()
	match_node.step_match(4.0)
	boss_mgr.step_boss(4.0, true)
	if not is_equal_approx(rt.state_timer, rem_before_pause) or not is_equal_approx(ball.get_boss_ball_speed_multiplier(), 2.0):
		push_error("Pause must freeze Electric Rail modifier timer.")
		_free_match(match_node)
		return false
	match_node.resume_match()

	# 2. Reduced-effects toggle remains safe with active trail & active rail.
	match_node.set_reduced_effects(true)
	boss_mgr.trigger_ability_by_id("electric_rail") # ignored safely while busy
	match_node.set_reduced_effects(false)

	# 3. Restart removes all transient Ball Modifier effects and resets runtime.
	match_node.start_new_match()
	if not boss_mgr.get_active_ball_modifiers().is_empty() or not is_equal_approx(ball.get_boss_ball_speed_multiplier(), 1.0) or rt.state != BossAbilityRuntime.AbilityState.IDLE:
		push_error("Restart must clear all Electric Rail nodes, restore ball speed, and reset runtime to IDLE.")
		_free_match(match_node)
		return false

	# 4. Encounter termination removes all transient effects and prevents further execution.
	_advance_to_playing(match_node)
	ball.global_position = Vector2(120.0, arena.get_center().y)
	ball.set_direction(Vector2(1.0, 0.45))
	ball.set_active(true)
	boss_mgr.trigger_ability_by_id("electric_rail", Vector2(200.0, arena.get_center().y))
	boss_mgr.step_boss(rt.data.telegraph_duration + 0.02, true)
	boss_mgr.step_boss(rt.data.cast_duration + 0.02, true)
	ball.global_position = Vector2(260.0, arena.get_center().y)
	boss_mgr.step_boss(0.016, true)

	boss_mgr.terminate_encounter(true)
	if not boss_mgr.get_active_ball_modifiers().is_empty() or not is_equal_approx(ball.get_boss_ball_speed_multiplier(), 1.0):
		push_error("Encounter termination must clear all Electric Rail modifiers and restore ball speed.")
		_free_match(match_node)
		return false
	if boss_mgr.trigger_ability_by_id("electric_rail"):
		push_error("Terminated encounter must not trigger electric_rail.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true


func _test_xeno_orb_and_quick_match_isolation() -> bool:
	var match_node := _instantiate_voltberus_match()
	if match_node == null:
		return false

	_advance_to_playing(match_node)
	var boss_mgr := match_node.get_boss_manager()
	var arena := match_node.get_node_or_null("Arena") as Arena
	var ball := match_node.get_node_or_null("Ball") as Ball
	var hud := match_node.get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var boss_lbl := hud.get_node_or_null("%BossStatusLabel") as Label

	# Activate 2x electric_rail first, then switch directly to Quick Match.
	ball.global_position = Vector2(120.0, arena.get_center().y)
	ball.set_direction(Vector2(1.0, 0.45))
	ball.set_active(true)
	var rail_rt := boss_mgr.get_ability_runtime("electric_rail")
	boss_mgr.trigger_ability_by_id("electric_rail", Vector2(200.0, arena.get_center().y))
	boss_mgr.step_boss(rail_rt.data.telegraph_duration + 0.02, true)
	boss_mgr.step_boss(rail_rt.data.cast_duration + 0.02, true)
	ball.global_position = Vector2(260.0, arena.get_center().y)
	boss_mgr.step_boss(0.016, true)

	match_node.configure_quick_match()
	if boss_mgr.is_enabled() or not boss_mgr.get_active_ball_modifiers().is_empty():
		push_error("Quick Match must disable BossManager and clear all Ball Modifier gates.")
		_free_match(match_node)
		return false
	if not is_equal_approx(ball.get_boss_ball_speed_multiplier(), 1.0) or not is_equal_approx(ball.get_effective_speed(), ball.starting_speed):
		push_error("Quick Match must restore ball speed and remain isolated from Voltberus modifiers.")
		_free_match(match_node)
		return false
	if boss_lbl != null and (boss_lbl.visible or not boss_lbl.text.is_empty()):
		push_error("Quick Match must hide and clear %BossStatusLabel after Voltberus.")
		_free_match(match_node)
		return false

	# Verify XENO-ORB Spore Cloud still functions identically.
	var cmp_mgr := CampaignManager.new(TEST_SAVE_PATH)
	match_node.configure_campaign_level(cmp_mgr.get_world("world_01"), cmp_mgr.get_level("w1_l10"))
	_advance_to_playing(match_node)
	var spore_rt := boss_mgr.get_ability_runtime("spore_cloud")
	if spore_rt == null or not boss_mgr.trigger_ability_by_id("spore_cloud"):
		push_error("XENO-ORB Spore Cloud failed to trigger after Voltberus.")
		_free_match(match_node)
		return false
	boss_mgr.step_boss(spore_rt.data.telegraph_duration + 0.02, true)
	boss_mgr.step_boss(spore_rt.data.cast_duration + 0.02, true)
	ball.global_position = spore_rt.target_rect.get_center()
	boss_mgr.step_boss(0.02, true)
	if not is_equal_approx(ball.get_boss_zone_speed_multiplier(), 0.72):
		push_error("Expected XENO-ORB Spore Cloud 0.72x slowdown to remain intact.")
		_free_match(match_node)
		return false

	_free_match(match_node)
	return true
