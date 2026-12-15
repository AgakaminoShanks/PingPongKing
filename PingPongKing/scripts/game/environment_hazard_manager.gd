class_name EnvironmentHazardManager
extends Node2D
## Reusable data-driven runtime coordinator for timed arena environmental hazards.
## Executes NORMAL -> WARNING -> SURGE -> RECOVERY -> NORMAL cycles strictly during
## active play, applying non-compounding Ball speed multipliers and theme visual cues.

signal hazard_state_changed(state_name: String, status_info: Dictionary)
signal surge_started(cycle_number: int, multiplier: float)
signal surge_ended(cycle_number: int)

enum HazardState {
	NORMAL = 0,
	WARNING = 1,
	SURGE = 2,
	RECOVERY = 3,
}

const DEFAULT_INITIAL_DELAY: float = 8.0
const DEFAULT_WARNING_DURATION: float = 1.5
const DEFAULT_SURGE_DURATION: float = 2.5
const DEFAULT_RECOVERY_DURATION: float = 7.0
const DEFAULT_SURGE_MULTIPLIER: float = 1.15
const TRANSITION_EPSILON: float = 0.0001

var _arena: Arena
var _ball: Ball
var _theme_renderer: WorldThemeRenderer

var _enabled: bool = false
var _paused: bool = false
var _reduced_effects: bool = false
var _hazard_type: String = ""
var _display_name: String = "POWER GRID SURGE"
var _initial_delay: float = DEFAULT_INITIAL_DELAY
var _warning_duration: float = DEFAULT_WARNING_DURATION
var _surge_duration: float = DEFAULT_SURGE_DURATION
var _recovery_duration: float = DEFAULT_RECOVERY_DURATION
var _ball_speed_multiplier: float = DEFAULT_SURGE_MULTIPLIER
var _primary_color: Color = Color(1.0, 0.88, 0.16, 1.0)
var _secondary_color: Color = Color(0.18, 0.92, 1.0, 1.0)

var _state: HazardState = HazardState.NORMAL
var _state_timer: float = 0.0
var _surge_cycle_count: int = 0


func configure(
	arena: Arena,
	ball: Ball,
	theme_renderer: WorldThemeRenderer,
	config: Dictionary,
	reduced_effects: bool = false
) -> void:
	clear_all()
	_arena = arena
	_ball = ball
	_theme_renderer = theme_renderer
	_reduced_effects = reduced_effects
	_enabled = bool(config.get("enabled", false))
	_hazard_type = str(config.get("hazard_type", "power_grid_surge" if _enabled else ""))
	_display_name = str(config.get("display_name", "POWER GRID SURGE"))
	_initial_delay = maxf(float(config.get("initial_delay", DEFAULT_INITIAL_DELAY)), 0.5)
	_warning_duration = maxf(float(config.get("warning_duration", DEFAULT_WARNING_DURATION)), 0.2)
	_surge_duration = maxf(float(config.get("surge_duration", DEFAULT_SURGE_DURATION)), 0.2)
	_recovery_duration = maxf(float(config.get("recovery_duration", DEFAULT_RECOVERY_DURATION)), 0.5)
	_ball_speed_multiplier = clampf(float(config.get("ball_speed_multiplier", DEFAULT_SURGE_MULTIPLIER)), 0.5, 1.75)

	var p_col: Variant = config.get("primary_color", Color(1.0, 0.88, 0.16, 1.0))
	_primary_color = p_col as Color if p_col is Color else Color(1.0, 0.88, 0.16, 1.0)
	var s_col: Variant = config.get("secondary_color", Color(0.18, 0.92, 1.0, 1.0))
	_secondary_color = s_col as Color if s_col is Color else Color(0.18, 0.92, 1.0, 1.0)

	_paused = false
	_surge_cycle_count = 0
	visible = _enabled

	if _enabled:
		_enter_state(HazardState.NORMAL, _initial_delay)
	else:
		_sync_ball_and_visuals()


func clear_all() -> void:
	_enabled = false
	_paused = false
	_state = HazardState.NORMAL
	_state_timer = 0.0
	_surge_cycle_count = 0
	visible = false
	if _ball != null:
		_ball.reset_environment_modifier()
	if _theme_renderer != null:
		_theme_renderer.clear_hazard_visuals()


func set_paused(paused: bool) -> void:
	_paused = paused


func is_paused() -> bool:
	return _paused


func set_reduced_effects(enabled: bool) -> void:
	_reduced_effects = enabled
	_sync_theme_visuals()


func is_enabled() -> bool:
	return _enabled


func get_state() -> HazardState:
	return _state


func get_state_name() -> String:
	match _state:
		HazardState.WARNING:
			return "WARNING"
		HazardState.SURGE:
			return "SURGE"
		HazardState.RECOVERY:
			return "RECOVERY"
		_:
			return "NORMAL"


func get_state_timer() -> float:
	return _state_timer


func get_surge_cycle_count() -> int:
	return _surge_cycle_count


func get_ball_speed_multiplier() -> float:
	return _ball_speed_multiplier if _enabled else 1.0


func get_status_dict() -> Dictionary:
	return {
		"enabled": _enabled,
		"hazard_type": _hazard_type,
		"display_name": _display_name,
		"state": _state,
		"state_name": get_state_name(),
		"remaining_seconds": maxf(_state_timer, 0.0),
		"cycle_count": _surge_cycle_count,
		"multiplier": _ball_speed_multiplier if _state == HazardState.SURGE else 1.0,
	}


func on_point_scored() -> void:
	if not _enabled:
		return
	if _state == HazardState.SURGE:
		var cycle_idx := _surge_cycle_count
		if _ball != null:
			_ball.reset_environment_modifier()
		surge_ended.emit(cycle_idx)
		_enter_state(HazardState.RECOVERY, _recovery_duration)
	elif _state == HazardState.WARNING:
		if _ball != null:
			_ball.reset_environment_modifier()
		_enter_state(HazardState.NORMAL, _initial_delay)
	else:
		if _ball != null:
			_ball.reset_environment_modifier()
		_sync_theme_visuals()


func step_hazards(delta: float, is_active_play: bool) -> void:
	if not _enabled or _paused or not is_active_play or delta <= 0.0:
		return

	var rem_dt := delta
	var guard := 0
	while rem_dt > 0.0 and guard < 12:
		guard += 1
		if rem_dt + TRANSITION_EPSILON >= _state_timer:
			rem_dt = maxf(rem_dt - _state_timer, 0.0)
			_advance_state()
		else:
			_state_timer -= rem_dt
			rem_dt = 0.0

	_sync_theme_visuals()


func _advance_state() -> void:
	match _state:
		HazardState.NORMAL:
			_enter_state(HazardState.WARNING, _warning_duration)
		HazardState.WARNING:
			_enter_state(HazardState.SURGE, _surge_duration)
		HazardState.SURGE:
			var cycle_idx := _surge_cycle_count
			if _ball != null:
				_ball.reset_environment_modifier()
			surge_ended.emit(cycle_idx)
			_enter_state(HazardState.RECOVERY, _recovery_duration)
		HazardState.RECOVERY:
			_enter_state(HazardState.NORMAL, 0.0)
			_enter_state(HazardState.WARNING, _warning_duration)


func _enter_state(new_state: HazardState, duration: float) -> void:
	_state = new_state
	_state_timer = maxf(duration, 0.0)

	if new_state == HazardState.SURGE:
		_surge_cycle_count += 1
		if _ball != null:
			_ball.set_environment_speed_multiplier(
				_ball_speed_multiplier,
				_hazard_type if not _hazard_type.is_empty() else "power_grid_surge",
				_primary_color,
				true
			)
		_sync_theme_visuals()
		hazard_state_changed.emit(get_state_name(), get_status_dict())
		surge_started.emit(_surge_cycle_count, _ball_speed_multiplier)
	else:
		if _ball != null:
			_ball.reset_environment_modifier()
		_sync_theme_visuals()
		hazard_state_changed.emit(get_state_name(), get_status_dict())


func _sync_ball_and_visuals() -> void:
	if _ball != null:
		if _enabled and _state == HazardState.SURGE:
			_ball.set_environment_speed_multiplier(
				_ball_speed_multiplier,
				_hazard_type if not _hazard_type.is_empty() else "power_grid_surge",
				_primary_color,
				true
			)
		else:
			_ball.reset_environment_modifier()
	_sync_theme_visuals()


func _sync_theme_visuals() -> void:
	if _theme_renderer == null:
		return
	if not _enabled:
		_theme_renderer.clear_hazard_visuals()
		return
	var intensity := 0.0
	if _state == HazardState.WARNING:
		var prog := 1.0 - clampf(_state_timer / maxf(_warning_duration, 0.01), 0.0, 1.0)
		intensity = 0.45 + 0.55 * prog
	elif _state == HazardState.SURGE:
		intensity = 1.0
	_theme_renderer.set_hazard_visual_state(
		get_state_name(),
		intensity,
		_primary_color,
		_secondary_color,
		_state_timer
	)
