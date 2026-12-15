class_name WorldThemeRenderer
extends Node2D
## Universal, data-driven 2D presentation renderer for PingPongKing.
## Renders layered Background -> Environmental Objects -> Pooled Particles ->
## Simulated 2D Lighting & Boss Auras strictly behind arena boundaries and actors
## without modifying arena bounds, physics, collisions, or touch input.

const DEFAULT_ANIMATION_INTERVAL: float = 0.05
const STANDARD_QUALITY_INTERVAL: float = 0.066

var _theme_id: String = WorldThemeCatalog.QUICK_MATCH_THEME_ID
var _environment_id: String = WorldThemeCatalog.QUICK_MATCH_ENV_ID
var _variant_key: String = "none"
var _arena_rect: Rect2 = Rect2(12.0, 100.0, 336.0, 516.0)
var _colors: Dictionary = {}
var _bg_profile: Dictionary = {}
var _lighting_profile: Dictionary = {}
var _animation_profile: Dictionary = {}
var _particle_profile: Dictionary = {}
var _decorations: Array = []
var _boss_profile: Dictionary = {}
var _hazard_visual_state: Dictionary = {
	"enabled": false,
	"hazard_type": "",
	"state_name": "NORMAL",
	"intensity": 0.0,
	"primary_color": Color(1.0, 0.88, 0.16, 1.0),
	"secondary_color": Color(0.18, 0.92, 1.0, 1.0),
	"time_left": 0.0,
	"zone_rect": Rect2(),
}

var _effects: WorldThemeEffects = WorldThemeEffects.new()

var _animated: bool = false
var _animation_enabled: bool = true
var _quality_mode: int = WorldThemeData.QualityTier.HIGH
var _anim_time: float = 0.0
var _redraw_timer: float = 0.0
var _update_interval: float = DEFAULT_ANIMATION_INTERVAL


func _ready() -> void:
	_sync_processing_state()


func apply_theme(theme_data: WorldThemeData, environment_id: String, arena_rect: Rect2) -> void:
	_arena_rect = arena_rect
	if theme_data == null:
		_reset_to_plain()
		return

	_theme_id = theme_data.theme_id
	var resolved_env_id := environment_id
	if not theme_data.has_environment(resolved_env_id):
		var env_ids := theme_data.get_environment_ids()
		resolved_env_id = env_ids[0] if not env_ids.is_empty() else WorldThemeCatalog.QUICK_MATCH_ENV_ID

	var env := theme_data.get_environment_config(resolved_env_id)
	_environment_id = str(env.get("id", resolved_env_id))
	_variant_key = str(env.get("variant", "none"))
	_colors = theme_data.resolve_colors_for_environment(_environment_id)
	_bg_profile = theme_data.get_background_profile(_environment_id)
	_lighting_profile = theme_data.get_lighting_profile(_environment_id)
	_animation_profile = theme_data.get_animation_profile(_environment_id)
	_particle_profile = theme_data.get_particle_profile(_environment_id)
	_decorations = theme_data.get_decorations_profile(_environment_id)
	_boss_profile = theme_data.get_boss_profile(_environment_id)

	_animated = bool(_animation_profile.get("enabled", false))
	_update_interval = clampf(float(_animation_profile.get("update_interval", DEFAULT_ANIMATION_INTERVAL)), 0.016, 0.25)
	_anim_time = 0.0
	_redraw_timer = 0.0

	var should_render := _variant_key != "none" and str(_bg_profile.get("mode", "none")) != "none"
	visible = should_render
	if should_render:
		_effects.configure(_particle_profile, _arena_rect, "%s:%s" % [_theme_id, _environment_id], _quality_mode)
	else:
		_effects.configure({"enabled": false}, _arena_rect, "none", _quality_mode)

	_sync_processing_state()
	queue_redraw()


func set_animation_enabled(enabled: bool) -> void:
	_animation_enabled = enabled
	_sync_processing_state()
	queue_redraw()


func is_animation_enabled() -> bool:
	return _animation_enabled


func set_quality_mode(mode: int) -> void:
	var clamped_mode := clampi(mode, WorldThemeData.QualityTier.REDUCED, WorldThemeData.QualityTier.HIGH)
	if _quality_mode == clamped_mode:
		return
	_quality_mode = clamped_mode
	_effects.set_quality_tier(_quality_mode)
	_sync_processing_state()
	queue_redraw()


func get_quality_mode() -> int:
	return _quality_mode


func set_reduced_effects(enabled: bool) -> void:
	set_quality_mode(WorldThemeData.QualityTier.REDUCED if enabled else WorldThemeData.QualityTier.HIGH)


func is_reduced_effects() -> bool:
	return _quality_mode == WorldThemeData.QualityTier.REDUCED


func get_active_theme_id() -> String:
	return _theme_id


func get_active_environment_id() -> String:
	return _environment_id


func get_active_variant_key() -> String:
	return _variant_key


func is_animated() -> bool:
	return _animated


func get_active_lighting_profile() -> Dictionary:
	return _lighting_profile.duplicate(true)


func get_active_particle_profile() -> Dictionary:
	return _particle_profile.duplicate(true)


func get_active_boss_profile() -> Dictionary:
	return _boss_profile.duplicate(true)


func get_active_particle_count() -> int:
	return _effects.get_active_count() if visible else 0


func get_active_decoration_count() -> int:
	return _decorations.size() if visible else 0


func set_hazard_visual_state(
	state_name: String,
	intensity: float,
	primary_col: Color = Color(1.0, 0.88, 0.16, 1.0),
	secondary_col: Color = Color(0.18, 0.92, 1.0, 1.0),
	time_left: float = 0.0,
	hazard_type: String = "",
	zone_rect: Rect2 = Rect2()
) -> void:
	var prev_state := str(_hazard_visual_state.get("state_name", "NORMAL"))
	var prev_enabled := bool(_hazard_visual_state.get("enabled", false))
	_hazard_visual_state = {
		"enabled": true,
		"hazard_type": hazard_type,
		"state_name": state_name,
		"intensity": clampf(intensity, 0.0, 1.0),
		"primary_color": primary_col,
		"secondary_color": secondary_col,
		"time_left": maxf(time_left, 0.0),
		"zone_rect": zone_rect,
	}
	var animating_hazard := state_name in ["WARNING", "SURGE", "ACTIVE"] and _quality_mode != WorldThemeData.QualityTier.REDUCED
	if not prev_enabled or prev_state != state_name or animating_hazard:
		queue_redraw()


func clear_hazard_visuals() -> void:
	_hazard_visual_state = {
		"enabled": false,
		"hazard_type": "",
		"state_name": "NORMAL",
		"intensity": 0.0,
		"primary_color": Color(1.0, 0.88, 0.16, 1.0),
		"secondary_color": Color(0.18, 0.92, 1.0, 1.0),
		"time_left": 0.0,
		"zone_rect": Rect2(),
	}
	queue_redraw()


func get_hazard_visual_state() -> Dictionary:
	return _hazard_visual_state.duplicate(true)


func step_effects(delta: float) -> void:
	if not visible or not _animated or not _animation_enabled:
		return
	if _quality_mode == WorldThemeData.QualityTier.REDUCED and bool(_animation_profile.get("reduced_mode_static", true)):
		return
	var speed_scale := float(_animation_profile.get("speed_scale", 1.0))
	var scaled_delta := delta * speed_scale
	_anim_time += scaled_delta
	_effects.step(scaled_delta)


func _process(delta: float) -> void:
	if not visible or not _animated or not _animation_enabled:
		return
	if _quality_mode == WorldThemeData.QualityTier.REDUCED and bool(_animation_profile.get("reduced_mode_static", true)):
		return

	var target_interval := _update_interval
	if _quality_mode == WorldThemeData.QualityTier.STANDARD:
		target_interval = maxf(target_interval, STANDARD_QUALITY_INTERVAL)

	_redraw_timer += delta
	if _redraw_timer >= target_interval:
		var step_dt := _redraw_timer
		_redraw_timer = 0.0
		step_effects(step_dt)
		queue_redraw()


func _draw() -> void:
	if not visible or _variant_key == "none":
		return

	var hull: Color = _bg_profile.get("hull_color", Color(0.0941176, 0.137255, 0.243137, 1))
	WorldThemeObjects.draw_background_layer(self, _arena_rect, _bg_profile, _colors, _anim_time, _quality_mode)
	WorldThemeObjects.draw_decorations(self, _arena_rect, _decorations, hull, _colors, _anim_time, _quality_mode, _hazard_visual_state)
	_effects.draw_particles(self, _anim_time, _quality_mode)
	WorldThemeObjects.draw_lighting_layer(self, _arena_rect, _lighting_profile, _boss_profile, _anim_time, _quality_mode, _hazard_visual_state)


func _reset_to_plain() -> void:
	_theme_id = WorldThemeCatalog.QUICK_MATCH_THEME_ID
	_environment_id = WorldThemeCatalog.QUICK_MATCH_ENV_ID
	_variant_key = "none"
	_bg_profile = {"mode": "none"}
	_lighting_profile = {"enabled": false}
	_animation_profile = {"enabled": false}
	_particle_profile = {"enabled": false}
	_decorations = []
	_boss_profile = {"enabled": false}
	clear_hazard_visuals()
	_animated = false
	visible = false
	_effects.configure({"enabled": false}, _arena_rect, "none", _quality_mode)
	set_process(false)
	queue_redraw()


func _sync_processing_state() -> void:
	var static_reduced := _quality_mode == WorldThemeData.QualityTier.REDUCED and bool(_animation_profile.get("reduced_mode_static", true))
	var should_process := visible and _animated and _animation_enabled and not static_reduced
	set_process(should_process)
