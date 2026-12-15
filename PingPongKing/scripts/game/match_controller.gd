class_name MatchController
extends Node2D
## Coordinates Stage 2 single-player Pong match states, scoring, serve rules,
## pause/resume, and restart without mixing UI rendering logic.

signal state_changed(new_state: int)
signal score_changed(player_score: int, ai_score: int)
signal match_ended(player_won: bool, player_score: int, ai_score: int)
signal campaign_match_completed(world_id: String, level_id: String, player_won: bool, player_score: int, ai_score: int)
signal campaign_match_evaluated(report: Dictionary)
signal exit_to_menu_requested

enum MatchState {
	READY_SERVE,
	PLAYING,
	POINT_SCORED,
	PAUSED,
	PLAYER_WON,
	PLAYER_LOST,
}

enum MatchMode {
	QUICK_MATCH,
	CAMPAIGN_MATCH,
}

const DEFAULT_TARGET_SCORE: int = 5
const DEFAULT_OPPONENT_NAME: String = "TRAINING BOT"
const DEFAULT_AI_MAX_SPEED: float = 200.0
const DEFAULT_AI_REACTION_SMOOTHING: float = 9.0
const DEFAULT_AI_DEAD_ZONE: float = 10.0
const DEFAULT_BALL_STARTING_SPEED: float = 220.0
const DEFAULT_BALL_SPEED_INCREMENT: float = 14.0

@export var target_score: int = 5
@export var serve_countdown_seconds: float = 1.2
@export var point_pause_seconds: float = 0.65
@export var opponent_name: String = "TRAINING BOT"
@export var paddle_margin_x: float = 16.0

var match_mode: MatchMode = MatchMode.QUICK_MATCH
var campaign_world_id: String = ""
var campaign_level_id: String = ""
var campaign_level_code: String = ""
var campaign_level_name: String = ""
var campaign_environment_id: String = ""
var campaign_objective_type: int = CampaignLevelData.ObjectiveType.WIN_MATCH
var campaign_objective_config: Dictionary = {}
var _active_theme_id: String = WorldThemeCatalog.QUICK_MATCH_THEME_ID
var _active_environment_id: String = WorldThemeCatalog.QUICK_MATCH_ENV_ID
var _has_explicit_config: bool = false
var _pending_opponent_config: Dictionary = {}
var _pending_powerup_config: Dictionary = {"enabled": false}
var _pending_rally_accel_config: Dictionary = {"enabled": false}
var _pending_env_mechanic_config: Dictionary = {"enabled": false}
var _pending_boss_id: String = ""
var _reduced_effects: bool = false
var _match_result_emitted: bool = false
var _active_objective_data: CampaignObjectiveData
var _objective_evaluator: CampaignObjectiveEvaluator = CampaignObjectiveEvaluator.new()
var _last_objective_report: Dictionary = {}

var state: MatchState = MatchState.READY_SERVE
var player_score: int = 0
var ai_score: int = 0

var _state_before_pause: MatchState = MatchState.READY_SERVE
var _state_timer: float = 0.0
var _next_serve_dir: int = 1
var _serve_angle_sign: float = 1.0

var _arena: Arena
var _player_paddle: PlayerPaddle
var _ai_paddle: AIPaddle
var _ball: Ball
var _hud: MatchHUD
var _left_goal: Area2D
var _right_goal: Area2D
var _theme_renderer: WorldThemeRenderer
var _power_up_manager: PowerUpManager
var _boss_manager: BossManager
var _hazard_manager: EnvironmentHazardManager
var _visual_nodes: Dictionary = {}


func _ready() -> void:
	_bind_scene_nodes()
	if _arena != null and _player_paddle != null and _ai_paddle != null and _ball != null:
		start_new_match()


func _exit_tree() -> void:
	if _hazard_manager != null:
		_hazard_manager.clear_all()
	_disconnect_signals()


func configure_quick_match() -> void:
	match_mode = MatchMode.QUICK_MATCH
	campaign_world_id = ""
	campaign_level_id = ""
	campaign_level_code = ""
	campaign_level_name = ""
	campaign_environment_id = ""
	campaign_objective_type = CampaignLevelData.ObjectiveType.WIN_MATCH
	campaign_objective_config = {}
	_active_objective_data = null
	_last_objective_report = {}
	_objective_evaluator.configure(null, DEFAULT_TARGET_SCORE)
	_active_theme_id = WorldThemeCatalog.QUICK_MATCH_THEME_ID
	_active_environment_id = WorldThemeCatalog.QUICK_MATCH_ENV_ID
	target_score = DEFAULT_TARGET_SCORE
	opponent_name = DEFAULT_OPPONENT_NAME
	_pending_opponent_config = {}
	_pending_powerup_config = {"enabled": false}
	_pending_rally_accel_config = {"enabled": false}
	_pending_env_mechanic_config = {"enabled": false}
	_pending_boss_id = ""
	_has_explicit_config = true
	if is_node_ready() and _arena != null and _player_paddle != null and _ai_paddle != null and _ball != null:
		start_new_match()


func configure_campaign_level(world_data: CampaignWorldData, level_data: CampaignLevelData) -> void:
	if level_data == null:
		configure_quick_match()
		return
	match_mode = MatchMode.CAMPAIGN_MATCH
	campaign_world_id = world_data.world_id if world_data != null else level_data.world_id
	campaign_level_id = level_data.level_id
	campaign_level_code = level_data.get_display_code()
	campaign_level_name = level_data.level_name
	campaign_environment_id = level_data.environment_id
	campaign_objective_type = level_data.objective_type
	campaign_objective_config = level_data.objective_config.duplicate(true)
	_active_objective_data = level_data.get_objective_data()
	_last_objective_report = {}
	var presentation := WorldThemeCatalog.resolve_presentation(campaign_world_id, campaign_environment_id)
	var resolved_theme := presentation.get("theme", null) as WorldThemeData
	_active_theme_id = resolved_theme.theme_id if resolved_theme != null else WorldThemeCatalog.QUICK_MATCH_THEME_ID
	_active_environment_id = str(presentation.get("environment_id", WorldThemeCatalog.QUICK_MATCH_ENV_ID))
	target_score = maxi(level_data.target_score, 1)
	_objective_evaluator.configure(_active_objective_data, target_score)
	opponent_name = level_data.get_opponent_name()
	_pending_opponent_config = level_data.opponent_config.duplicate(true)
	_pending_powerup_config = level_data.get_powerup_config()
	_pending_rally_accel_config = level_data.get_rally_acceleration_config()
	_pending_env_mechanic_config = level_data.get_environment_mechanic_config()
	_pending_boss_id = level_data.boss_id
	_has_explicit_config = true
	if is_node_ready() and _arena != null and _player_paddle != null and _ai_paddle != null and _ball != null:
		start_new_match()


func is_campaign_match() -> bool:
	return match_mode == MatchMode.CAMPAIGN_MATCH


func get_active_theme_id() -> String:
	return _active_theme_id


func get_active_environment_id() -> String:
	return _active_environment_id


func get_theme_renderer() -> WorldThemeRenderer:
	return _theme_renderer


func get_power_up_manager() -> PowerUpManager:
	return _power_up_manager


func get_boss_manager() -> BossManager:
	return _boss_manager


func get_environment_hazard_manager() -> EnvironmentHazardManager:
	return _hazard_manager


func get_active_boss_profile() -> Dictionary:
	var theme := WorldThemeCatalog.get_theme_for_world(campaign_world_id) if match_mode == MatchMode.CAMPAIGN_MATCH and not campaign_world_id.is_empty() else WorldThemeCatalog.get_quick_match_theme()
	return theme.get_boss_profile(_active_environment_id)


func get_objective_evaluator() -> CampaignObjectiveEvaluator:
	return _objective_evaluator


func get_last_objective_report() -> Dictionary:
	return _last_objective_report.duplicate(true)


func apply_campaign_completion_result(completion_result: Dictionary) -> void:
	if match_mode == MatchMode.CAMPAIGN_MATCH and _hud != null and not _last_objective_report.is_empty():
		_hud.set_campaign_result_details(_last_objective_report, completion_result)


func set_visual_quality_mode(mode: int) -> void:
	if _theme_renderer != null:
		_theme_renderer.set_quality_mode(mode)


func set_reduced_effects(enabled: bool) -> void:
	_reduced_effects = enabled
	if _theme_renderer != null:
		_theme_renderer.set_reduced_effects(enabled)
	if _power_up_manager != null:
		_power_up_manager.set_reduced_effects(enabled)
	if _boss_manager != null:
		_boss_manager.set_reduced_effects(enabled)
	if _hazard_manager != null:
		_hazard_manager.set_reduced_effects(enabled)
	if _ai_paddle != null:
		_ai_paddle.set_reduced_effects(enabled)
	if _ball != null:
		_ball.set_reduced_effects(enabled)


func set_theme_animation_enabled(enabled: bool) -> void:
	if _theme_renderer != null:
		_theme_renderer.set_animation_enabled(enabled)


func get_campaign_context() -> Dictionary:
	return {
		"match_mode": match_mode,
		"world_id": campaign_world_id,
		"level_id": campaign_level_id,
		"level_code": campaign_level_code,
		"level_name": campaign_level_name,
		"environment_id": campaign_environment_id,
		"theme_id": _active_theme_id,
		"resolved_environment_id": _active_environment_id,
		"boss_id": _pending_boss_id,
		"objective_type": campaign_objective_type,
		"objective_supported": _active_objective_data.is_supported() if _active_objective_data != null else true,
		"objective_config": campaign_objective_config.duplicate(true),
		"objective_data": _active_objective_data.to_dict() if _active_objective_data != null else {},
		"powerup_config": _pending_powerup_config.duplicate(true),
		"rally_acceleration_config": _pending_rally_accel_config.duplicate(true),
		"environment_mechanic_config": _pending_env_mechanic_config.duplicate(true),
	}


func setup_dependencies(
	arena: Arena,
	player_paddle: PlayerPaddle,
	ai_paddle: AIPaddle,
	ball: Ball,
	hud: MatchHUD = null,
	left_goal: Area2D = null,
	right_goal: Area2D = null,
	power_up_manager: PowerUpManager = null,
	boss_manager: BossManager = null,
	hazard_manager: EnvironmentHazardManager = null
) -> void:
	_disconnect_signals()
	_arena = arena
	_player_paddle = player_paddle
	_ai_paddle = ai_paddle
	_ball = ball
	_hud = hud
	_left_goal = left_goal
	_right_goal = right_goal
	if power_up_manager != null:
		_power_up_manager = power_up_manager
	if boss_manager != null:
		_boss_manager = boss_manager
	if hazard_manager != null:
		_hazard_manager = hazard_manager
	_connect_signals()


func start_new_match() -> void:
	_apply_match_configuration()
	player_score = 0
	ai_score = 0
	_match_result_emitted = false
	_last_objective_report = {}
	_next_serve_dir = 1
	_serve_angle_sign = 1.0
	_state_before_pause = MatchState.READY_SERVE

	if match_mode == MatchMode.CAMPAIGN_MATCH:
		if _active_objective_data == null:
			var fallback_cfg := campaign_objective_config.duplicate(true)
			fallback_cfg["objective_type"] = CampaignLevelData._map_level_enum_to_objective_enum(campaign_objective_type)
			fallback_cfg["target_score"] = target_score
			_active_objective_data = CampaignObjectiveData.from_dict(fallback_cfg, target_score)
		_objective_evaluator.configure(_active_objective_data, target_score)
	else:
		_objective_evaluator.configure(null, target_score)

	if _arena != null:
		var center := _arena.get_center()
		if _player_paddle != null:
			_player_paddle.reset_power_up_modifiers()
			_player_paddle.reset_boss_modifiers()
			_player_paddle.configure(_arena, Vector2(_arena.get_left_x() + paddle_margin_x, center.y))
			_player_paddle.set_input_enabled(false)
		if _ai_paddle != null:
			_ai_paddle.reset_power_up_modifiers()
			_ai_paddle.reset_boss_modifiers()
			_ai_paddle.set_reduced_effects(_reduced_effects)
			_ai_paddle.configure(_arena, Vector2(_arena.get_right_x() - paddle_margin_x, center.y))
			_ai_paddle.set_active(false)
		if _ball != null:
			_ball.reset_power_up_modifiers()
			_ball.reset_boss_modifiers()
			_ball.reset_environment_modifier()
			_ball.configure_rally_acceleration(_pending_rally_accel_config if match_mode == MatchMode.CAMPAIGN_MATCH else {"enabled": false})
			_ball.configure(_arena)
			_ball.set_active(false)

	var boss_data: BossData = null
	if match_mode == MatchMode.CAMPAIGN_MATCH and not _pending_boss_id.is_empty():
		boss_data = BossCatalog.get_boss(_pending_boss_id)

	var pu_cfg: Dictionary = _pending_powerup_config if match_mode == MatchMode.CAMPAIGN_MATCH else {"enabled": false}
	if _power_up_manager != null:
		_power_up_manager.set_boss_manager(_boss_manager if boss_data != null else null)
		_power_up_manager.configure(_arena, _player_paddle, _ai_paddle, _ball, pu_cfg, _reduced_effects)

	var haz_cfg: Dictionary = _pending_env_mechanic_config if match_mode == MatchMode.CAMPAIGN_MATCH else {"enabled": false}
	var haz_enabled := bool(haz_cfg.get("enabled", false))

	if _hud != null:
		_hud.set_boss_encounter(boss_data)
		_hud.set_hazard_enabled(haz_enabled, str(haz_cfg.get("display_name", "POWER GRID SURGE")))
		_hud.set_opponent_name(opponent_name, target_score)
		_hud.set_scores(player_score, ai_score)
		_hud.set_paused_visible(false)
		_hud.hide_match_result()
		_hud.set_powerups_enabled(bool(pu_cfg.get("enabled", false)))
		_hud.clear_powerups()
		if match_mode == MatchMode.CAMPAIGN_MATCH and _active_objective_data != null:
			_hud.set_objective_info(_active_objective_data.display_name, _active_objective_data.description)
			_hud.update_objective_status(_objective_evaluator.get_live_status(player_score, ai_score))
		else:
			_hud.set_objective_info("", "")

	if _boss_manager != null:
		_boss_manager.configure(boss_data, _arena, _player_paddle, _ai_paddle, _ball, _power_up_manager, _reduced_effects)
	elif _ai_paddle != null:
		_ai_paddle.set_boss_visual_profile({})

	if _hazard_manager != null:
		_hazard_manager.configure(_arena, _ball, _theme_renderer, haz_cfg, _reduced_effects)
		if _hud != null and _hazard_manager.is_enabled():
			_hud.update_hazard_status(_hazard_manager.get_status_dict())
	elif _theme_renderer != null:
		_theme_renderer.clear_hazard_visuals()

	score_changed.emit(player_score, ai_score)
	_enter_serve_state()


func _apply_match_configuration() -> void:
	if _has_explicit_config:
		if _ai_paddle != null:
			_ai_paddle.max_speed = maxf(float(_pending_opponent_config.get("ai_max_speed", DEFAULT_AI_MAX_SPEED)), 40.0)
			_ai_paddle.reaction_smoothing = maxf(float(_pending_opponent_config.get("ai_reaction_smoothing", DEFAULT_AI_REACTION_SMOOTHING)), 1.0)
			_ai_paddle.reaction_dead_zone = maxf(float(_pending_opponent_config.get("ai_dead_zone", DEFAULT_AI_DEAD_ZONE)), 0.0)
			_ai_paddle.reaction_delay = clampf(float(_pending_opponent_config.get("ai_reaction_delay", 0.0)), 0.0, 0.35)
			_ai_paddle.prediction_accuracy = clampf(float(_pending_opponent_config.get("ai_prediction_accuracy", 0.0)), 0.0, 1.0)
			_ai_paddle.mistake_probability = clampf(float(_pending_opponent_config.get("ai_mistake_probability", 0.0)), 0.0, 0.35)
		if _ball != null:
			_ball.starting_speed = maxf(float(_pending_opponent_config.get("ball_starting_speed", DEFAULT_BALL_STARTING_SPEED)), 80.0)
			_ball.speed_increment = maxf(float(_pending_opponent_config.get("ball_speed_increment", DEFAULT_BALL_SPEED_INCREMENT)), 0.0)
	_apply_theme_presentation()
	if _hud != null:
		if match_mode == MatchMode.CAMPAIGN_MATCH:
			_hud.set_match_context(campaign_level_code, "LEVEL SELECT")
		else:
			_hud.set_match_context("", "MAIN MENU")


func _apply_theme_presentation() -> void:
	var presentation: Dictionary
	if match_mode == MatchMode.CAMPAIGN_MATCH and not campaign_world_id.is_empty():
		presentation = WorldThemeCatalog.resolve_presentation(campaign_world_id, campaign_environment_id)
	else:
		presentation = WorldThemeCatalog.resolve_presentation("", WorldThemeCatalog.QUICK_MATCH_ENV_ID)

	var theme := presentation.get("theme", null) as WorldThemeData
	var env_id := str(presentation.get("environment_id", WorldThemeCatalog.QUICK_MATCH_ENV_ID))
	_active_theme_id = theme.theme_id if theme != null else WorldThemeCatalog.QUICK_MATCH_THEME_ID
	_active_environment_id = env_id

	if theme != null:
		var colors := theme.resolve_colors_for_environment(env_id)
		_set_visual_color("outer_backdrop", colors["backdrop"])
		_set_visual_color("playfield", colors["playfield"])
		_set_visual_color("center_line", colors["center_line"])
		_set_visual_color("left_goal_line", colors["left_goal"])
		_set_visual_color("right_goal_line", colors["right_goal"])
		_set_visual_color("top_wall", colors["wall"])
		_set_visual_color("bottom_wall", colors["wall"])
		_set_visual_color("player_paddle", colors["player_paddle"])
		_set_visual_color("ai_paddle", colors["ai_paddle"])
		_set_visual_color("ball", colors["ball"])
		if _ball != null and colors["ball"] is Color:
			_ball.set_base_visual_color(colors["ball"] as Color)

	if _theme_renderer != null:
		var playfield := _arena.get_playfield_rect() if _arena != null else Rect2(12.0, 100.0, 336.0, 516.0)
		_theme_renderer.apply_theme(theme, env_id, playfield)
	if _hud != null:
		var boss_prof := theme.get_boss_profile(env_id) if theme != null and match_mode == MatchMode.CAMPAIGN_MATCH else {"enabled": false}
		_hud.set_boss_presentation(boss_prof)


func _set_visual_color(key: String, color_value: Variant) -> void:
	var rect := _visual_nodes.get(key, null) as ColorRect
	if rect != null and color_value is Color:
		rect.color = color_value as Color


func pause_match() -> void:
	if state != MatchState.READY_SERVE and state != MatchState.PLAYING and state != MatchState.POINT_SCORED:
		return
	_state_before_pause = state
	_set_state(MatchState.PAUSED)
	if _ball != null:
		_ball.set_active(false)
	if _player_paddle != null:
		_player_paddle.set_input_enabled(false)
	if _ai_paddle != null:
		_ai_paddle.set_active(false)
	if _power_up_manager != null:
		_power_up_manager.set_paused(true)
	if _boss_manager != null:
		_boss_manager.set_paused(true)
	if _hazard_manager != null:
		_hazard_manager.set_paused(true)
	if _hud != null:
		_hud.set_paused_visible(true)


func resume_match() -> void:
	if state != MatchState.PAUSED:
		return
	if _hud != null:
		_hud.set_paused_visible(false)
	if _power_up_manager != null:
		_power_up_manager.set_paused(false)
	if _boss_manager != null:
		_boss_manager.set_paused(false)
	if _hazard_manager != null:
		_hazard_manager.set_paused(false)
	_set_state(_state_before_pause)
	if state == MatchState.PLAYING:
		if _ball != null:
			_ball.set_active(true)
		if _player_paddle != null:
			_player_paddle.set_input_enabled(true)
		if _ai_paddle != null:
			_ai_paddle.set_active(true)


func score_point(player_scored: bool) -> void:
	if state != MatchState.PLAYING:
		return

	if _ball != null:
		_ball.set_active(false)
		_ball.reset_rally_acceleration_state()
		_ball.reset_environment_modifier()
	if _hazard_manager != null:
		_hazard_manager.on_point_scored()
		if _hud != null and _hazard_manager.is_enabled():
			_hud.update_hazard_status(_hazard_manager.get_status_dict())
	if _player_paddle != null:
		_player_paddle.set_input_enabled(false)
	if _ai_paddle != null:
		_ai_paddle.set_active(false)

	if player_scored:
		player_score += 1
		# AI conceded the point, so serve travels toward AI (+1).
		_next_serve_dir = 1
	else:
		ai_score += 1
		# Player conceded the point, so serve travels toward Player (-1).
		_next_serve_dir = -1

	score_changed.emit(player_score, ai_score)
	if _hud != null:
		_hud.set_scores(player_score, ai_score)
	if _boss_manager != null and _boss_manager.is_enabled():
		_boss_manager.on_scores_updated(player_score, ai_score)

	if match_mode == MatchMode.CAMPAIGN_MATCH and _objective_evaluator.is_configured():
		var score_eval := _objective_evaluator.on_score_changed(player_score, ai_score)
		if _hud != null:
			_hud.update_objective_status(_objective_evaluator.get_live_status(player_score, ai_score))
		if bool(score_eval.get("mandatory_failed", false)) and player_score < target_score and ai_score < target_score:
			_finalize_match_end(false)
			return

	if player_score >= target_score:
		_finalize_match_end(true)
	elif ai_score >= target_score:
		_finalize_match_end(false)
	else:
		_set_state(MatchState.POINT_SCORED)
		_state_timer = point_pause_seconds
		if _hud != null:
			_hud.show_point_scored(player_scored)


func _finalize_match_end(player_won_match: bool) -> void:
	if _ball != null:
		_ball.set_active(false)
		_ball.reset_rally_acceleration_state()
	if _player_paddle != null:
		_player_paddle.set_input_enabled(false)
	if _ai_paddle != null:
		_ai_paddle.set_active(false)
	if _power_up_manager != null:
		_power_up_manager.clear_all()
	else:
		if _player_paddle != null:
			_player_paddle.reset_power_up_modifiers()
		if _ai_paddle != null:
			_ai_paddle.reset_power_up_modifiers()
		if _ball != null:
			_ball.reset_power_up_modifiers()

	if match_mode == MatchMode.CAMPAIGN_MATCH and _objective_evaluator.is_configured():
		_last_objective_report = _objective_evaluator.evaluate_match_end(player_won_match, player_score, ai_score)
	else:
		_last_objective_report = {
			"match_won": player_won_match,
			"objective_completed": player_won_match,
			"level_cleared": player_won_match,
			"player_score": player_score,
			"ai_score": ai_score,
		}

	var outcome_success := bool(_last_objective_report.get("level_cleared", player_won_match)) if match_mode == MatchMode.CAMPAIGN_MATCH else player_won_match
	if _boss_manager != null:
		_boss_manager.terminate_encounter(outcome_success)
	else:
		if _player_paddle != null:
			_player_paddle.reset_boss_modifiers()
		if _ai_paddle != null:
			_ai_paddle.reset_boss_modifiers()
		if _ball != null:
			_ball.reset_boss_modifiers()
	if _hazard_manager != null:
		_hazard_manager.clear_all()
	elif _ball != null:
		_ball.reset_environment_modifier()
	_set_state(MatchState.PLAYER_WON if outcome_success else MatchState.PLAYER_LOST)
	if _hud != null:
		_hud.hide_center_banner()
		_hud.clear_powerups()
		_hud.clear_boss_hud()
		_hud.clear_hazard_hud()
		_hud.show_match_result(outcome_success, player_score, ai_score)
		if match_mode == MatchMode.CAMPAIGN_MATCH:
			_hud.set_campaign_result_details(_last_objective_report)
	if not _match_result_emitted:
		_match_result_emitted = true
		match_ended.emit(outcome_success, player_score, ai_score)
		if match_mode == MatchMode.CAMPAIGN_MATCH:
			campaign_match_evaluated.emit(_last_objective_report.duplicate(true))
			campaign_match_completed.emit(campaign_world_id, campaign_level_id, outcome_success, player_score, ai_score)


func _physics_process(delta: float) -> void:
	step_match(delta)


func step_match(delta: float) -> void:
	match state:
		MatchState.READY_SERVE:
			if _power_up_manager != null:
				_power_up_manager.step_powerups(delta, false)
			if _boss_manager != null:
				_boss_manager.step_boss(delta, false)
			if _hazard_manager != null:
				_hazard_manager.step_hazards(delta, false)
			_state_timer -= delta
			if _hud != null:
				_hud.show_serve_countdown(maxf(_state_timer, 0.0), _next_serve_dir)
			if _state_timer <= 0.0:
				_begin_rally()
		MatchState.PLAYING:
			if _ball != null and _ai_paddle != null:
				_ai_paddle.update_ball_observation(_ball.global_position, _ball.velocity)
			if _power_up_manager != null:
				_power_up_manager.step_powerups(delta, true)
			if _boss_manager != null:
				_boss_manager.step_boss(delta, true)
			if _hazard_manager != null:
				_hazard_manager.step_hazards(delta, true)
				if _hud != null and _hazard_manager.is_enabled():
					_hud.update_hazard_status(_hazard_manager.get_status_dict())
			if match_mode == MatchMode.CAMPAIGN_MATCH and _objective_evaluator.is_configured():
				var step_res := _objective_evaluator.step(delta, true)
				if _hud != null:
					_hud.update_objective_status(_objective_evaluator.get_live_status(player_score, ai_score))
				if bool(step_res.get("mandatory_failed", false)):
					_finalize_match_end(false)
					return
			_check_goal_boundaries()
		MatchState.POINT_SCORED:
			if _power_up_manager != null:
				_power_up_manager.step_powerups(delta, false)
			if _boss_manager != null:
				_boss_manager.step_boss(delta, false)
			if _hazard_manager != null:
				_hazard_manager.step_hazards(delta, false)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_enter_serve_state()
		_:
			pass


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if state == MatchState.PAUSED:
			resume_match()
			_mark_input_handled()
		elif state in [MatchState.READY_SERVE, MatchState.PLAYING, MatchState.POINT_SCORED]:
			pause_match()
			_mark_input_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if state in [MatchState.READY_SERVE, MatchState.PLAYING, MatchState.POINT_SCORED]:
			pause_match()


func _mark_input_handled() -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()


func _enter_serve_state() -> void:
	_set_state(MatchState.READY_SERVE)
	_state_timer = serve_countdown_seconds
	if _ball != null:
		_ball.reset_to_center()
	if _player_paddle != null:
		_player_paddle.set_input_enabled(false)
	if _ai_paddle != null:
		_ai_paddle.set_active(false)
	if _hud != null:
		_hud.show_serve_countdown(_state_timer, _next_serve_dir)


func _begin_rally() -> void:
	_set_state(MatchState.PLAYING)
	if _hud != null:
		_hud.hide_center_banner()
	if _player_paddle != null:
		_player_paddle.set_input_enabled(true)
	if _ai_paddle != null:
		_ai_paddle.set_active(true)
	if _ball != null:
		_ball.launch_serve(_next_serve_dir, _serve_angle_sign)
		_serve_angle_sign *= -1.0


func _check_goal_boundaries() -> void:
	if _ball == null or _arena == null or state != MatchState.PLAYING:
		return
	if _ball.global_position.x < _arena.get_left_x() - _ball.ball_radius:
		if _power_up_manager != null and _power_up_manager.try_shield_deflect_at_goal(-1):
			return
		score_point(false)
	elif _ball.global_position.x > _arena.get_right_x() + _ball.ball_radius:
		if _power_up_manager != null and _power_up_manager.try_shield_deflect_at_goal(1):
			return
		score_point(true)


func _set_state(new_state: MatchState) -> void:
	state = new_state
	state_changed.emit(state)


func _bind_scene_nodes() -> void:
	var arena := get_node_or_null("Arena") as Arena
	var player_paddle := get_node_or_null("PlayerPaddle") as PlayerPaddle
	var ai_paddle := get_node_or_null("AIPaddle") as AIPaddle
	var ball := get_node_or_null("Ball") as Ball
	var hud := get_node_or_null("HUDLayer/MatchHUD") as MatchHUD
	var left_goal := get_node_or_null("Arena/LeftGoal") as Area2D
	var right_goal := get_node_or_null("Arena/RightGoal") as Area2D
	_theme_renderer = get_node_or_null("Arena/WorldThemeRenderer") as WorldThemeRenderer
	_power_up_manager = get_node_or_null("Arena/PowerUpManager") as PowerUpManager
	_boss_manager = get_node_or_null("Arena/BossManager") as BossManager
	_hazard_manager = get_node_or_null("Arena/EnvironmentHazardManager") as EnvironmentHazardManager
	_visual_nodes = {
		"outer_backdrop": get_node_or_null("Arena/OuterBackdrop") as ColorRect,
		"playfield": get_node_or_null("Arena/PlayfieldFill") as ColorRect,
		"center_line": get_node_or_null("Arena/CenterLine") as ColorRect,
		"left_goal_line": get_node_or_null("Arena/LeftGoalLine") as ColorRect,
		"right_goal_line": get_node_or_null("Arena/RightGoalLine") as ColorRect,
		"top_wall": get_node_or_null("Arena/TopWallVisual") as ColorRect,
		"bottom_wall": get_node_or_null("Arena/BottomWallVisual") as ColorRect,
		"player_paddle": get_node_or_null("PlayerPaddle/Visual") as ColorRect,
		"ai_paddle": get_node_or_null("AIPaddle/Visual") as ColorRect,
		"ball": get_node_or_null("Ball/Visual") as ColorRect,
	}
	setup_dependencies(arena, player_paddle, ai_paddle, ball, hud, left_goal, right_goal, _power_up_manager, _boss_manager, _hazard_manager)


func _connect_signals() -> void:
	if _left_goal != null and not _left_goal.body_entered.is_connected(_on_left_goal_body_entered):
		_left_goal.body_entered.connect(_on_left_goal_body_entered)
	if _right_goal != null and not _right_goal.body_entered.is_connected(_on_right_goal_body_entered):
		_right_goal.body_entered.connect(_on_right_goal_body_entered)
	if _ball != null and not _ball.paddle_bounced.is_connected(_on_ball_paddle_bounced):
		_ball.paddle_bounced.connect(_on_ball_paddle_bounced)
	if _hud != null:
		if not _hud.pause_pressed.is_connected(pause_match):
			_hud.pause_pressed.connect(pause_match)
		if not _hud.resume_pressed.is_connected(resume_match):
			_hud.resume_pressed.connect(resume_match)
		if not _hud.restart_pressed.is_connected(start_new_match):
			_hud.restart_pressed.connect(start_new_match)
		if not _hud.menu_pressed.is_connected(_on_menu_pressed):
			_hud.menu_pressed.connect(_on_menu_pressed)
	if _power_up_manager != null:
		if not _power_up_manager.power_up_collected.is_connected(_on_power_up_collected):
			_power_up_manager.power_up_collected.connect(_on_power_up_collected)
		if not _power_up_manager.power_up_expired.is_connected(_on_power_up_expired):
			_power_up_manager.power_up_expired.connect(_on_power_up_expired)
		if not _power_up_manager.active_effects_changed.is_connected(_on_active_powerups_changed):
			_power_up_manager.active_effects_changed.connect(_on_active_powerups_changed)
		if not _power_up_manager.shield_deflected.is_connected(_on_shield_deflected):
			_power_up_manager.shield_deflected.connect(_on_shield_deflected)
	if _boss_manager != null:
		if not _boss_manager.boss_phase_changed.is_connected(_on_boss_phase_changed):
			_boss_manager.boss_phase_changed.connect(_on_boss_phase_changed)
		if not _boss_manager.ability_state_changed.is_connected(_on_boss_ability_state_changed):
			_boss_manager.ability_state_changed.connect(_on_boss_ability_state_changed)
		if not _boss_manager.ability_telegraphed.is_connected(_on_boss_ability_telegraphed):
			_boss_manager.ability_telegraphed.connect(_on_boss_ability_telegraphed)
		if not _boss_manager.ability_countered.is_connected(_on_boss_ability_countered):
			_boss_manager.ability_countered.connect(_on_boss_ability_countered)
	if _hazard_manager != null:
		if not _hazard_manager.hazard_state_changed.is_connected(_on_hazard_state_changed):
			_hazard_manager.hazard_state_changed.connect(_on_hazard_state_changed)
		if not _hazard_manager.surge_started.is_connected(_on_surge_started):
			_hazard_manager.surge_started.connect(_on_surge_started)
		if not _hazard_manager.surge_ended.is_connected(_on_surge_ended):
			_hazard_manager.surge_ended.connect(_on_surge_ended)
		if not _hazard_manager.hazard_activated.is_connected(_on_hazard_activated):
			_hazard_manager.hazard_activated.connect(_on_hazard_activated)
		if not _hazard_manager.hazard_deactivated.is_connected(_on_hazard_deactivated):
			_hazard_manager.hazard_deactivated.connect(_on_hazard_deactivated)
		if not _hazard_manager.arc_deflected.is_connected(_on_arc_deflected):
			_hazard_manager.arc_deflected.connect(_on_arc_deflected)


func _disconnect_signals() -> void:
	if _left_goal != null and _left_goal.body_entered.is_connected(_on_left_goal_body_entered):
		_left_goal.body_entered.disconnect(_on_left_goal_body_entered)
	if _right_goal != null and _right_goal.body_entered.is_connected(_on_right_goal_body_entered):
		_right_goal.body_entered.disconnect(_on_right_goal_body_entered)
	if _ball != null and _ball.paddle_bounced.is_connected(_on_ball_paddle_bounced):
		_ball.paddle_bounced.disconnect(_on_ball_paddle_bounced)
	if _hud != null:
		if _hud.pause_pressed.is_connected(pause_match):
			_hud.pause_pressed.disconnect(pause_match)
		if _hud.resume_pressed.is_connected(resume_match):
			_hud.resume_pressed.disconnect(resume_match)
		if _hud.restart_pressed.is_connected(start_new_match):
			_hud.restart_pressed.disconnect(start_new_match)
		if _hud.menu_pressed.is_connected(_on_menu_pressed):
			_hud.menu_pressed.disconnect(_on_menu_pressed)
	if _power_up_manager != null:
		if _power_up_manager.power_up_collected.is_connected(_on_power_up_collected):
			_power_up_manager.power_up_collected.disconnect(_on_power_up_collected)
		if _power_up_manager.power_up_expired.is_connected(_on_power_up_expired):
			_power_up_manager.power_up_expired.disconnect(_on_power_up_expired)
		if _power_up_manager.active_effects_changed.is_connected(_on_active_powerups_changed):
			_power_up_manager.active_effects_changed.disconnect(_on_active_powerups_changed)
		if _power_up_manager.shield_deflected.is_connected(_on_shield_deflected):
			_power_up_manager.shield_deflected.disconnect(_on_shield_deflected)
	if _boss_manager != null:
		if _boss_manager.boss_phase_changed.is_connected(_on_boss_phase_changed):
			_boss_manager.boss_phase_changed.disconnect(_on_boss_phase_changed)
		if _boss_manager.ability_state_changed.is_connected(_on_boss_ability_state_changed):
			_boss_manager.ability_state_changed.disconnect(_on_boss_ability_state_changed)
		if _boss_manager.ability_telegraphed.is_connected(_on_boss_ability_telegraphed):
			_boss_manager.ability_telegraphed.disconnect(_on_boss_ability_telegraphed)
		if _boss_manager.ability_countered.is_connected(_on_boss_ability_countered):
			_boss_manager.ability_countered.disconnect(_on_boss_ability_countered)
	if _hazard_manager != null:
		if _hazard_manager.hazard_state_changed.is_connected(_on_hazard_state_changed):
			_hazard_manager.hazard_state_changed.disconnect(_on_hazard_state_changed)
		if _hazard_manager.surge_started.is_connected(_on_surge_started):
			_hazard_manager.surge_started.disconnect(_on_surge_started)
		if _hazard_manager.surge_ended.is_connected(_on_surge_ended):
			_hazard_manager.surge_ended.disconnect(_on_surge_ended)
		if _hazard_manager.hazard_activated.is_connected(_on_hazard_activated):
			_hazard_manager.hazard_activated.disconnect(_on_hazard_activated)
		if _hazard_manager.hazard_deactivated.is_connected(_on_hazard_deactivated):
			_hazard_manager.hazard_deactivated.disconnect(_on_hazard_deactivated)
		if _hazard_manager.arc_deflected.is_connected(_on_arc_deflected):
			_hazard_manager.arc_deflected.disconnect(_on_arc_deflected)


func _on_left_goal_body_entered(body: Node2D) -> void:
	if body == _ball:
		if _power_up_manager != null and state == MatchState.PLAYING and _power_up_manager.try_shield_deflect_at_goal(-1):
			return
		score_point(false)


func _on_right_goal_body_entered(body: Node2D) -> void:
	if body == _ball:
		if _power_up_manager != null and state == MatchState.PLAYING and _power_up_manager.try_shield_deflect_at_goal(1):
			return
		score_point(true)


func _on_ball_paddle_bounced(paddle_side: int) -> void:
	if _boss_manager != null and state == MatchState.PLAYING:
		_boss_manager.on_paddle_bounced(paddle_side)


func _on_power_up_collected(data: PowerUpData, collector_side: int) -> void:
	if _hud != null and data != null:
		var side_tag := "YOU" if collector_side < 0 else "AI"
		_hud.show_powerup_banner("%s: %s" % [side_tag, data.display_name], data.primary_color)


func _on_power_up_expired(data: PowerUpData, _target_side: int) -> void:
	if _hud != null and data != null and state == MatchState.PLAYING:
		_hud.show_powerup_banner("%s ENDED" % data.display_name, Color(0.580392, 0.639216, 0.721569, 1))


func _on_active_powerups_changed(effects_summary: Array) -> void:
	if _hud != null:
		_hud.update_active_powerups(effects_summary)


func _on_shield_deflected(_defending_side: int) -> void:
	if _hud != null:
		_hud.show_powerup_banner("SHIELD BLOCKED!", Color(0.203922, 0.827451, 0.6, 1))


func _on_boss_phase_changed(phase_number: int, phase_name: String) -> void:
	if _hud != null and state == MatchState.PLAYING:
		_hud.show_boss_banner("PHASE %d · %s" % [phase_number, phase_name], Color(0.66, 0.28, 0.96, 1))


func _on_boss_ability_state_changed(_ability_id: String, _new_state: int, status_info: Dictionary) -> void:
	if _hud != null and _boss_manager != null and _boss_manager.is_enabled():
		_hud.update_boss_status(status_info)


func _on_boss_ability_telegraphed(ability_data: BossAbilityData, _target_pos: Vector2) -> void:
	if _hud != null and ability_data != null:
		_hud.show_boss_banner("! %s INCOMING !" % ability_data.display_name, Color(0.984314, 0.74902, 0.141176, 1))


func _on_boss_ability_countered(ability_data: BossAbilityData) -> void:
	if _hud != null and ability_data != null:
		var verb := str(ability_data.counter_params.get("counter_banner_verb", "DISPERSED"))
		_hud.show_boss_banner("%s %s!" % [ability_data.display_name, verb], Color(0.133, 0.827, 0.933, 1))


func _on_hazard_state_changed(state_name: String, status_info: Dictionary) -> void:
	if _hud != null and _hazard_manager != null and _hazard_manager.is_enabled():
		_hud.update_hazard_status(status_info)
		if state == MatchState.PLAYING and state_name == "WARNING":
			var haz_type := str(status_info.get("hazard_type", _hazard_manager.get_hazard_type()))
			var warn_msg := "! POWER SURGE WARNING !"
			var warn_col := Color(1.0, 0.85, 0.16, 1)
			if haz_type == "arc_discharge":
				warn_msg = "! CONDUIT WARNING !"
			elif haz_type == "magnetic_field":
				warn_msg = "! MAGNETIC WARNING !"
				warn_col = Color(0.18, 0.92, 1.0, 1)
			_hud.show_hazard_banner(warn_msg, warn_col)


func _on_surge_started(_cycle_number: int, multiplier: float) -> void:
	if _hud != null and state == MatchState.PLAYING:
		var pct := int(round((multiplier - 1.0) * 100.0))
		_hud.show_hazard_banner("POWER SURGE · +%d%% BALL SPEED" % pct, Color(0.18, 0.92, 1.0, 1))


func _on_surge_ended(_cycle_number: int) -> void:
	if _hud != null and state == MatchState.PLAYING:
		_hud.show_hazard_banner("SURGE ENDED · NORMAL SPEED", Color(0.203922, 0.827451, 0.6, 1))


func _on_hazard_activated(hazard_type: String, _cycle_number: int, _zone_rect: Rect2) -> void:
	if _hud != null and state == MatchState.PLAYING:
		if hazard_type == "arc_discharge":
			_hud.show_hazard_banner("ARC DISCHARGE ACTIVE!", Color(0.18, 0.92, 1.0, 1))
		elif hazard_type == "magnetic_field":
			_hud.show_hazard_banner("STATIC CLING ACTIVE!", Color(0.68, 0.38, 1.0, 1))


func _on_hazard_deactivated(hazard_type: String, _cycle_number: int) -> void:
	if _hud != null and state == MatchState.PLAYING:
		if hazard_type == "arc_discharge":
			_hud.show_hazard_banner("GRID RECOVERING", Color(0.203922, 0.827451, 0.6, 1))
		elif hazard_type == "magnetic_field":
			_hud.show_hazard_banner("FIELD RECOVERING", Color(0.203922, 0.827451, 0.6, 1))


func _on_arc_deflected(_contact_pos: Vector2, _new_direction: Vector2, _cycle_number: int) -> void:
	if _hud != null and state == MatchState.PLAYING:
		_hud.show_hazard_banner("ARC DEFLECTION!", Color(1.0, 0.86, 0.16, 1))


func _on_menu_pressed() -> void:
	exit_to_menu_requested.emit()
