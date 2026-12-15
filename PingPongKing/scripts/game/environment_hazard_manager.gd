class_name EnvironmentHazardManager
extends Node2D
## Reusable data-driven runtime coordinator for timed arena environmental hazards.
## Supports speed-based hazards (power_grid_surge), discrete trajectory hazards
## (arc_discharge), and smooth electromagnetic attraction fields (magnetic_field)
## without colliding with other modifiers.

signal hazard_state_changed(state_name: String, status_info: Dictionary)
signal surge_started(cycle_number: int, multiplier: float)
signal surge_ended(cycle_number: int)
signal hazard_activated(hazard_type: String, cycle_number: int, zone_rect: Rect2)
signal hazard_deactivated(hazard_type: String, cycle_number: int)
signal arc_deflected(contact_pos: Vector2, new_direction: Vector2, cycle_number: int)
signal magnetic_pulled(ball_pos: Vector2, new_direction: Vector2, cycle_number: int)

enum HazardState {
	NORMAL = 0,
	WARNING = 1,
	ACTIVE = 2,
	RECOVERY = 3,
}

const DEFAULT_INITIAL_DELAY: float = 8.0
const DEFAULT_WARNING_DURATION: float = 1.5
const DEFAULT_ACTIVE_DURATION: float = 2.5
const DEFAULT_RECOVERY_DURATION: float = 7.0
const DEFAULT_SURGE_MULTIPLIER: float = 1.15
const DEFAULT_ZONE_SIZE: Vector2 = Vector2(88.0, 116.0)
const DEFAULT_DEFLECTION_BASE_DEG: float = 24.0
const DEFAULT_DEFLECTION_OFFSET_DEG: float = 10.0
const DEFAULT_MAX_DEFLECTION_ANGLE_DEG: float = 50.0
const DEFAULT_MAGNETIC_RADIUS: float = 72.0
const DEFAULT_MAGNETIC_TURN_RATE_DEG: float = 32.0
const DEFAULT_MAX_MAGNETIC_DEVIATION_DEG: float = 18.0
const DEFAULT_MAX_MAGNETIC_ANGLE_DEG: float = 50.0
const MIN_PADDLE_CLEARANCE_X: float = 48.0
const MIN_WALL_CLEARANCE_Y: float = 20.0
const TRANSITION_EPSILON: float = 0.0001
const BURST_LIFETIME: float = 0.35
const MAX_MAG_TRAIL_POINTS: int = 10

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
var _active_duration: float = DEFAULT_ACTIVE_DURATION
var _recovery_duration: float = DEFAULT_RECOVERY_DURATION
var _ball_speed_multiplier: float = DEFAULT_SURGE_MULTIPLIER
var _primary_color: Color = Color(1.0, 0.88, 0.16, 1.0)
var _secondary_color: Color = Color(0.18, 0.92, 1.0, 1.0)

var _zone_size: Vector2 = DEFAULT_ZONE_SIZE
var _zone_rel_x: float = 0.50
var _zone_y_offsets: Array[float] = [-110.0, 110.0]
var _deflection_base_deg: float = DEFAULT_DEFLECTION_BASE_DEG
var _deflection_offset_deg: float = DEFAULT_DEFLECTION_OFFSET_DEG
var _max_deflection_angle_deg: float = DEFAULT_MAX_DEFLECTION_ANGLE_DEG
var _magnetic_field_radius: float = DEFAULT_MAGNETIC_RADIUS
var _magnetic_turn_rate_deg_per_sec: float = DEFAULT_MAGNETIC_TURN_RATE_DEG
var _max_magnetic_deviation_deg: float = DEFAULT_MAX_MAGNETIC_DEVIATION_DEG
var _max_magnetic_angle_deg: float = DEFAULT_MAX_MAGNETIC_ANGLE_DEG

var _state: HazardState = HazardState.NORMAL
var _state_timer: float = 0.0
var _cycle_count: int = 0
var _zone_rect: Rect2 = Rect2()
var _magnetic_pole_pos: Vector2 = Vector2.ZERO
var _last_pole_pos: Vector2 = Vector2.ZERO
var _cycle_triggered: bool = false
var _cycle_deviation_used_deg: float = 0.0
var _ball_in_zone: bool = false
var _prev_ball_pos: Vector2 = Vector2.ZERO
var _has_prev_ball_pos: bool = false
var _anim_time: float = 0.0
var _discharge_bursts: Array[Dictionary] = []
var _mag_trail_points: PackedVector2Array = PackedVector2Array()
var _mag_trail_count: int = 0
var _mag_trail_sample_timer: float = 0.0


func _init() -> void:
	_mag_trail_points.resize(MAX_MAG_TRAIL_POINTS)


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
	var default_name := "POWER GRID SURGE"
	if _hazard_type == "arc_discharge":
		default_name = "ARC DISCHARGE"
	elif _hazard_type == "magnetic_field":
		default_name = "STATIC CLING"
	_display_name = str(config.get("display_name", default_name))
	_initial_delay = maxf(float(config.get("initial_delay", DEFAULT_INITIAL_DELAY)), 0.5)
	_warning_duration = maxf(float(config.get("warning_duration", DEFAULT_WARNING_DURATION)), 0.2)
	_active_duration = maxf(float(config.get("active_duration", config.get("surge_duration", DEFAULT_ACTIVE_DURATION))), 0.2)
	_recovery_duration = maxf(float(config.get("recovery_duration", DEFAULT_RECOVERY_DURATION)), 0.5)
	var default_mult := 1.0 if (_hazard_type == "arc_discharge" or _hazard_type == "magnetic_field") else DEFAULT_SURGE_MULTIPLIER
	_ball_speed_multiplier = clampf(float(config.get("ball_speed_multiplier", default_mult)), 0.5, 1.75)

	var raw_size: Variant = config.get("zone_size", DEFAULT_ZONE_SIZE)
	_zone_size = raw_size as Vector2 if raw_size is Vector2 else DEFAULT_ZONE_SIZE
	_zone_rel_x = clampf(float(config.get("zone_rel_x", 0.50)), 0.25, 0.75)
	_zone_y_offsets.clear()
	var raw_offsets: Variant = config.get("zone_y_offsets", [-110.0, 110.0])
	if raw_offsets is Array:
		for item in (raw_offsets as Array):
			_zone_y_offsets.append(float(item))
	if _zone_y_offsets.is_empty():
		_zone_y_offsets = [-110.0, 110.0]

	_deflection_base_deg = clampf(float(config.get("deflection_base_deg", DEFAULT_DEFLECTION_BASE_DEG)), 5.0, 40.0)
	_deflection_offset_deg = clampf(float(config.get("deflection_offset_deg", DEFAULT_DEFLECTION_OFFSET_DEG)), 0.0, 20.0)
	_max_deflection_angle_deg = clampf(float(config.get("max_deflection_angle_deg", DEFAULT_MAX_DEFLECTION_ANGLE_DEG)), 20.0, 56.0)
	_magnetic_field_radius = clampf(float(config.get("magnetic_field_radius", DEFAULT_MAGNETIC_RADIUS)), 40.0, 120.0)
	_magnetic_turn_rate_deg_per_sec = clampf(float(config.get("magnetic_turn_rate_deg_per_sec", DEFAULT_MAGNETIC_TURN_RATE_DEG)), 5.0, 90.0)
	_max_magnetic_deviation_deg = clampf(float(config.get("max_magnetic_deviation_deg", DEFAULT_MAX_MAGNETIC_DEVIATION_DEG)), 1.0, 30.0)
	_max_magnetic_angle_deg = clampf(float(config.get("max_magnetic_angle_deg", DEFAULT_MAX_MAGNETIC_ANGLE_DEG)), 20.0, 56.0)

	var p_col: Variant = config.get("primary_color", Color(1.0, 0.88, 0.16, 1.0))
	_primary_color = p_col as Color if p_col is Color else Color(1.0, 0.88, 0.16, 1.0)
	var s_col: Variant = config.get("secondary_color", Color(0.18, 0.92, 1.0, 1.0))
	_secondary_color = s_col as Color if s_col is Color else Color(0.18, 0.92, 1.0, 1.0)

	_paused = false
	_cycle_count = 0
	_zone_rect = Rect2()
	_magnetic_pole_pos = Vector2.ZERO
	_last_pole_pos = Vector2.ZERO
	_cycle_triggered = false
	_cycle_deviation_used_deg = 0.0
	_ball_in_zone = false
	_has_prev_ball_pos = false
	_anim_time = 0.0
	_discharge_bursts.clear()
	_mag_trail_count = 0
	_mag_trail_sample_timer = 0.0
	visible = _enabled

	if _enabled:
		_enter_state(HazardState.NORMAL, _initial_delay)
	else:
		_sync_ball_and_visuals()
	queue_redraw()


func clear_all() -> void:
	_enabled = false
	_paused = false
	_state = HazardState.NORMAL
	_state_timer = 0.0
	_cycle_count = 0
	_zone_rect = Rect2()
	_magnetic_pole_pos = Vector2.ZERO
	_last_pole_pos = Vector2.ZERO
	_cycle_triggered = false
	_cycle_deviation_used_deg = 0.0
	_ball_in_zone = false
	_has_prev_ball_pos = false
	_anim_time = 0.0
	_discharge_bursts.clear()
	_mag_trail_count = 0
	_mag_trail_sample_timer = 0.0
	visible = false
	if _ball != null:
		_ball.reset_environment_modifier()
	if _theme_renderer != null:
		_theme_renderer.clear_hazard_visuals()
	queue_redraw()


func set_paused(paused: bool) -> void:
	_paused = paused


func is_paused() -> bool:
	return _paused


func set_reduced_effects(enabled: bool) -> void:
	_reduced_effects = enabled
	if enabled:
		_discharge_bursts.clear()
		_mag_trail_count = 0
	_sync_theme_visuals()
	queue_redraw()


func is_enabled() -> bool:
	return _enabled


func get_hazard_type() -> String:
	return _hazard_type


func get_state() -> HazardState:
	return _state


func get_state_name() -> String:
	match _state:
		HazardState.WARNING:
			return "WARNING"
		HazardState.ACTIVE:
			return "SURGE" if _hazard_type == "power_grid_surge" else "ACTIVE"
		HazardState.RECOVERY:
			return "RECOVERY"
		_:
			return "NORMAL"


func get_state_timer() -> float:
	return _state_timer


func get_surge_cycle_count() -> int:
	return _cycle_count


func get_cycle_count() -> int:
	return _cycle_count


func get_ball_speed_multiplier() -> float:
	return _ball_speed_multiplier if _enabled and _hazard_type == "power_grid_surge" else 1.0


func get_hazard_zone_rect() -> Rect2:
	return _zone_rect


func get_magnetic_pole_position() -> Vector2:
	return _magnetic_pole_pos


func get_magnetic_field_radius() -> float:
	return _magnetic_field_radius


func get_cycle_deviation_deg() -> float:
	return _cycle_deviation_used_deg


func is_zone_discharged() -> bool:
	return _cycle_triggered


func is_ball_in_zone() -> bool:
	return _ball_in_zone


func is_ball_in_magnetic_field() -> bool:
	return _hazard_type == "magnetic_field" and _ball_in_zone


func get_status_dict() -> Dictionary:
	return {
		"enabled": _enabled,
		"hazard_type": _hazard_type,
		"display_name": _display_name,
		"state": _state,
		"state_name": get_state_name(),
		"remaining_seconds": maxf(_state_timer, 0.0),
		"cycle_count": _cycle_count,
		"multiplier": _ball_speed_multiplier if _state == HazardState.ACTIVE and _hazard_type == "power_grid_surge" else 1.0,
		"zone_rect": _zone_rect,
		"pole_pos": _magnetic_pole_pos,
		"field_radius": _magnetic_field_radius,
		"deviation_used_deg": _cycle_deviation_used_deg,
		"zone_discharged": _cycle_triggered,
	}


func on_point_scored() -> void:
	if not _enabled:
		return
	_cycle_triggered = false
	_cycle_deviation_used_deg = 0.0
	_ball_in_zone = false
	_has_prev_ball_pos = false
	_discharge_bursts.clear()
	_mag_trail_count = 0
	_mag_trail_sample_timer = 0.0
	if _state == HazardState.ACTIVE:
		var cycle_idx := _cycle_count
		_zone_rect = Rect2()
		_magnetic_pole_pos = Vector2.ZERO
		if _hazard_type == "power_grid_surge" and _ball != null:
			_ball.reset_environment_modifier()
		if _hazard_type == "power_grid_surge":
			surge_ended.emit(cycle_idx)
		hazard_deactivated.emit(_hazard_type, cycle_idx)
		_enter_state(HazardState.RECOVERY, _recovery_duration)
	elif _state == HazardState.WARNING:
		_zone_rect = Rect2()
		_magnetic_pole_pos = Vector2.ZERO
		_last_pole_pos = Vector2.ZERO
		if _hazard_type == "power_grid_surge" and _ball != null:
			_ball.reset_environment_modifier()
		_enter_state(HazardState.NORMAL, _initial_delay)
	else:
		if _hazard_type == "power_grid_surge" and _ball != null:
			_ball.reset_environment_modifier()
		_sync_theme_visuals()
	queue_redraw()


func step_hazards(delta: float, is_active_play: bool) -> void:
	if not _enabled or _paused or delta <= 0.0:
		return
	if not is_active_play:
		_has_prev_ball_pos = false
		_ball_in_zone = false
		_mag_trail_count = 0
		return

	_anim_time += delta
	_step_bursts(delta)

	var rem_dt := delta
	var active_dt := 0.0
	var guard := 0
	while rem_dt > 0.0 and guard < 12:
		guard += 1
		if rem_dt + TRANSITION_EPSILON >= _state_timer:
			var step_slice := maxf(_state_timer, 0.0)
			if _state == HazardState.ACTIVE:
				active_dt += step_slice
			rem_dt = maxf(rem_dt - _state_timer, 0.0)
			_advance_state()
		else:
			if _state == HazardState.ACTIVE:
				active_dt += rem_dt
			_state_timer -= rem_dt
			rem_dt = 0.0

	if _hazard_type == "arc_discharge":
		_evaluate_arc_discharge()
	elif _hazard_type == "magnetic_field":
		_evaluate_magnetic_field(active_dt)

	_sync_theme_visuals()
	if (_hazard_type == "arc_discharge" or _hazard_type == "magnetic_field") and (
		_state == HazardState.WARNING
		or _state == HazardState.ACTIVE
		or (_hazard_type == "magnetic_field" and _state == HazardState.RECOVERY)
		or not _discharge_bursts.is_empty()
	):
		queue_redraw()


func compute_arc_deflection_direction(current_dir: Vector2, contact_pos: Vector2, zone_rect: Rect2) -> Vector2:
	var dir := current_dir.normalized() if current_dir.length_squared() > 0.0001 else Vector2.RIGHT
	var sign_x := 1.0 if dir.x >= 0.0 else -1.0
	var cur_angle_deg := rad_to_deg(atan2(dir.y, maxf(absf(dir.x), 0.0001)))

	var center_y := zone_rect.get_center().y
	var half_h := maxf(zone_rect.size.y * 0.5, 1.0)
	var offset_y := contact_pos.y - center_y
	var rel_y := clampf(offset_y / half_h, -1.0, 1.0)

	var push_sign: float
	if absf(offset_y) >= 2.0:
		push_sign = -1.0 if offset_y < 0.0 else 1.0
	else:
		push_sign = 1.0 if dir.y >= 0.0 else -1.0

	var kick_deg := _deflection_base_deg + _deflection_offset_deg * absf(rel_y)
	var candidate_deg := cur_angle_deg + push_sign * kick_deg
	var final_deg: float
	if absf(candidate_deg) > _max_deflection_angle_deg:
		final_deg = clampf(cur_angle_deg - push_sign * kick_deg, -_max_deflection_angle_deg, _max_deflection_angle_deg)
	else:
		final_deg = candidate_deg

	var final_rad := deg_to_rad(final_deg)
	return Vector2(sign_x * cos(final_rad), sin(final_rad)).normalized()


func _advance_state() -> void:
	match _state:
		HazardState.NORMAL:
			_enter_state(HazardState.WARNING, _warning_duration)
		HazardState.WARNING:
			_enter_state(HazardState.ACTIVE, _active_duration)
		HazardState.ACTIVE:
			var cycle_idx := _cycle_count
			if _hazard_type == "power_grid_surge" and _ball != null:
				_ball.reset_environment_modifier()
			if _hazard_type == "power_grid_surge":
				surge_ended.emit(cycle_idx)
			hazard_deactivated.emit(_hazard_type, cycle_idx)
			_enter_state(HazardState.RECOVERY, _recovery_duration)
		HazardState.RECOVERY:
			_enter_state(HazardState.NORMAL, 0.0)
			_enter_state(HazardState.WARNING, _warning_duration)


func _enter_state(new_state: HazardState, duration: float) -> void:
	_state = new_state
	_state_timer = maxf(duration, 0.0)

	if new_state == HazardState.WARNING:
		_cycle_triggered = false
		_cycle_deviation_used_deg = 0.0
		_ball_in_zone = false
		_mag_trail_count = 0
		if _hazard_type == "arc_discharge" or _hazard_type == "magnetic_field":
			_zone_rect = _compute_zone_rect(_cycle_count)
			_magnetic_pole_pos = _zone_rect.get_center() if _hazard_type == "magnetic_field" else Vector2.ZERO
		else:
			_zone_rect = Rect2()
			_magnetic_pole_pos = Vector2.ZERO
		if _hazard_type == "power_grid_surge" and _ball != null:
			_ball.reset_environment_modifier()
		_sync_theme_visuals()
		hazard_state_changed.emit(get_state_name(), get_status_dict())
		queue_redraw()
		return

	if new_state == HazardState.ACTIVE:
		if (_hazard_type == "arc_discharge" or _hazard_type == "magnetic_field") and _zone_rect.size == Vector2.ZERO:
			_zone_rect = _compute_zone_rect(_cycle_count)
		_magnetic_pole_pos = _zone_rect.get_center() if _hazard_type == "magnetic_field" else Vector2.ZERO
		if _hazard_type == "magnetic_field":
			_last_pole_pos = _magnetic_pole_pos
		_cycle_count += 1
		_cycle_triggered = false
		_cycle_deviation_used_deg = 0.0
		_ball_in_zone = false
		_mag_trail_count = 0
		_mag_trail_sample_timer = 0.0
		if _hazard_type == "power_grid_surge" and _ball != null:
			_ball.set_environment_speed_multiplier(
				_ball_speed_multiplier,
				_hazard_type if not _hazard_type.is_empty() else "power_grid_surge",
				_primary_color,
				true
			)
		_sync_theme_visuals()
		hazard_state_changed.emit(get_state_name(), get_status_dict())
		if _hazard_type == "power_grid_surge":
			surge_started.emit(_cycle_count, _ball_speed_multiplier)
		hazard_activated.emit(_hazard_type, _cycle_count, _zone_rect)
		queue_redraw()
		return

	# NORMAL or RECOVERY
	_zone_rect = Rect2()
	_magnetic_pole_pos = Vector2.ZERO
	if new_state == HazardState.NORMAL:
		_last_pole_pos = Vector2.ZERO
	_cycle_triggered = false
	_cycle_deviation_used_deg = 0.0
	_ball_in_zone = false
	_mag_trail_count = 0
	if _hazard_type == "power_grid_surge" and _ball != null:
		_ball.reset_environment_modifier()
	_sync_theme_visuals()
	hazard_state_changed.emit(get_state_name(), get_status_dict())
	queue_redraw()


func _compute_zone_rect(cycle_idx: int) -> Rect2:
	var arena_rect := _arena.get_playfield_rect() if _arena != null else Rect2(12.0, 100.0, 336.0, 516.0)
	var max_w := maxf(arena_rect.size.x - MIN_PADDLE_CLEARANCE_X * 2.0, 48.0)
	var max_h := maxf(arena_rect.size.y * 0.35, 48.0)
	var z_size := Vector2(clampf(_zone_size.x, 48.0, max_w), clampf(_zone_size.y, 48.0, max_h))

	var raw_cx := arena_rect.position.x + arena_rect.size.x * _zone_rel_x
	var min_cx := arena_rect.position.x + MIN_PADDLE_CLEARANCE_X + z_size.x * 0.5
	var max_cx := arena_rect.end.x - MIN_PADDLE_CLEARANCE_X - z_size.x * 0.5
	if min_cx > max_cx:
		min_cx = arena_rect.get_center().x
		max_cx = arena_rect.get_center().x
	var cx := clampf(raw_cx, min_cx, max_cx)

	var y_offset: float = _zone_y_offsets[cycle_idx % _zone_y_offsets.size()] if not _zone_y_offsets.is_empty() else 0.0
	var raw_cy := arena_rect.get_center().y + y_offset
	var min_cy := arena_rect.position.y + MIN_WALL_CLEARANCE_Y + z_size.y * 0.5
	var max_cy := arena_rect.end.y - MIN_WALL_CLEARANCE_Y - z_size.y * 0.5
	if min_cy > max_cy:
		min_cy = arena_rect.get_center().y
		max_cy = arena_rect.get_center().y
	var cy := clampf(raw_cy, min_cy, max_cy)

	return Rect2(Vector2(cx - z_size.x * 0.5, cy - z_size.y * 0.5), z_size)


func _evaluate_arc_discharge() -> void:
	if _state != HazardState.ACTIVE or _zone_rect.size == Vector2.ZERO or _ball == null or not _ball.is_active():
		_ball_in_zone = false
		_has_prev_ball_pos = false
		return

	var curr_pos := _ball.global_position
	var hit_rect := _zone_rect.grow(_ball.ball_radius)
	var inside_now := hit_rect.has_point(curr_pos)

	if not _cycle_triggered:
		var seg_start := curr_pos
		if _has_prev_ball_pos:
			seg_start = _prev_ball_pos
		elif _ball.has_previous_position():
			seg_start = _ball.get_previous_position()

		var hit_info := _segment_intersects_rect(seg_start, curr_pos, hit_rect)
		if bool(hit_info["hit"]) or inside_now:
			var contact_pos: Vector2 = hit_info["point"] if bool(hit_info["hit"]) else curr_pos
			var new_dir := compute_arc_deflection_direction(_ball.get_direction(), contact_pos, _zone_rect)
			_cycle_triggered = true
			_ball_in_zone = true
			_ball.set_direction(new_dir)
			if not _reduced_effects:
				_discharge_bursts.append({
					"pos": contact_pos,
					"timer": BURST_LIFETIME,
				})
			arc_deflected.emit(contact_pos, new_dir, _cycle_count)
			hazard_state_changed.emit(get_state_name(), get_status_dict())
			queue_redraw()

	_ball_in_zone = inside_now
	_prev_ball_pos = curr_pos
	_has_prev_ball_pos = true


func _evaluate_magnetic_field(delta: float) -> void:
	if _state != HazardState.ACTIVE or _zone_rect.size == Vector2.ZERO or _ball == null or not _ball.is_active() or delta <= 0.0:
		_ball_in_zone = false
		_mag_trail_count = 0
		return

	var curr_pos := _ball.global_position
	var eff_radius := _magnetic_field_radius + _ball.ball_radius
	var dist := curr_pos.distance_to(_magnetic_pole_pos)
	var inside_now := dist <= eff_radius
	_ball_in_zone = inside_now

	if not inside_now:
		_mag_trail_count = 0
		return

	if not _reduced_effects:
		_mag_trail_sample_timer += delta
		if _mag_trail_count == 0 or _mag_trail_sample_timer >= 0.032:
			_mag_trail_sample_timer = 0.0
			_append_mag_trail_point(curr_pos)

	var remaining_budget := maxf(_max_magnetic_deviation_deg - _cycle_deviation_used_deg, 0.0)
	if remaining_budget <= 0.0001:
		return

	var dir := _ball.get_direction()
	if dir.length_squared() <= 0.0001:
		return
	dir = dir.normalized()

	var sign_x := 1.0 if dir.x >= 0.0 else -1.0
	var cur_angle_deg := rad_to_deg(atan2(dir.y, maxf(absf(dir.x), 0.0001)))
	var dy := _magnetic_pole_pos.y - curr_pos.y
	var radial_factor := clampf(1.0 - (dist / maxf(eff_radius, 1.0)) * 0.45, 0.35, 1.0)
	var vertical_factor := clampf(dy / 16.0, -1.0, 1.0)
	var raw_step_deg := _magnetic_turn_rate_deg_per_sec * delta * radial_factor * vertical_factor
	if absf(raw_step_deg) <= 0.0001:
		return

	var clamped_mag := minf(absf(raw_step_deg), remaining_budget)
	var step_deg := clamped_mag * (1.0 if raw_step_deg >= 0.0 else -1.0)
	var target_angle_deg := clampf(cur_angle_deg + step_deg, -_max_magnetic_angle_deg, _max_magnetic_angle_deg)
	var applied_deg := absf(target_angle_deg - cur_angle_deg)
	if applied_deg <= 0.0001:
		return

	var target_rad := deg_to_rad(target_angle_deg)
	var new_dir := Vector2(sign_x * cos(target_rad), sin(target_rad)).normalized()
	_ball.set_direction(new_dir)
	_cycle_deviation_used_deg += applied_deg
	magnetic_pulled.emit(curr_pos, new_dir, _cycle_count)


func _append_mag_trail_point(pt: Vector2) -> void:
	if _mag_trail_count < MAX_MAG_TRAIL_POINTS:
		_mag_trail_points[_mag_trail_count] = pt
		_mag_trail_count += 1
		return
	for i in range(MAX_MAG_TRAIL_POINTS - 1):
		_mag_trail_points[i] = _mag_trail_points[i + 1]
	_mag_trail_points[MAX_MAG_TRAIL_POINTS - 1] = pt


static func _segment_intersects_rect(p0: Vector2, p1: Vector2, rect: Rect2) -> Dictionary:
	if rect.has_point(p0):
		return {"hit": true, "point": p0}
	if rect.has_point(p1):
		return {"hit": true, "point": p1}

	var d := p1 - p0
	var t_min := 0.0
	var t_max := 1.0

	if absf(d.x) < 0.00001:
		if p0.x < rect.position.x or p0.x > rect.end.x:
			return {"hit": false, "point": Vector2.ZERO}
	else:
		var inv_x := 1.0 / d.x
		var tx1 := (rect.position.x - p0.x) * inv_x
		var tx2 := (rect.end.x - p0.x) * inv_x
		t_min = maxf(t_min, minf(tx1, tx2))
		t_max = minf(t_max, maxf(tx1, tx2))

	if absf(d.y) < 0.00001:
		if p0.y < rect.position.y or p0.y > rect.end.y:
			return {"hit": false, "point": Vector2.ZERO}
	else:
		var inv_y := 1.0 / d.y
		var ty1 := (rect.position.y - p0.y) * inv_y
		var ty2 := (rect.end.y - p0.y) * inv_y
		t_min = maxf(t_min, minf(ty1, ty2))
		t_max = minf(t_max, maxf(ty1, ty2))

	if t_max >= t_min and t_min >= 0.0 and t_min <= 1.0:
		return {"hit": true, "point": p0 + d * t_min}
	return {"hit": false, "point": Vector2.ZERO}


func _step_bursts(delta: float) -> void:
	for idx in range(_discharge_bursts.size() - 1, -1, -1):
		var b: Dictionary = _discharge_bursts[idx]
		var rem := float(b.get("timer", 0.0)) - delta
		if rem <= 0.0:
			_discharge_bursts.remove_at(idx)
		else:
			b["timer"] = rem
			_discharge_bursts[idx] = b


func _sync_ball_and_visuals() -> void:
	if _ball != null:
		if _enabled and _state == HazardState.ACTIVE and _hazard_type == "power_grid_surge":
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
	elif _state == HazardState.ACTIVE:
		intensity = 1.0
	elif _state == HazardState.RECOVERY:
		intensity = 0.25
	_theme_renderer.set_hazard_visual_state(
		get_state_name(),
		intensity,
		_primary_color,
		_secondary_color,
		_state_timer,
		_hazard_type,
		_zone_rect
	)


func _draw() -> void:
	if not _enabled:
		return
	if _hazard_type == "magnetic_field":
		_draw_magnetic_field()
		return
	if _hazard_type != "arc_discharge":
		return

	if _zone_rect.size != Vector2.ZERO:
		var r := _zone_rect
		var steel := Color(0.14, 0.17, 0.23, 0.92)
		var bracket_h := minf(r.size.y * 0.42, 42.0)
		var left_emitter := Rect2(r.position.x - 4.0, r.get_center().y - bracket_h * 0.5, 6.0, bracket_h)
		var right_emitter := Rect2(r.end.x - 2.0, r.get_center().y - bracket_h * 0.5, 6.0, bracket_h)

		if _state == HazardState.WARNING:
			var prog := 1.0 - clampf(_state_timer / maxf(_warning_duration, 0.01), 0.0, 1.0)
			var pulse := 0.75 if _reduced_effects else (0.55 + 0.45 * sin(_anim_time * 12.0))
			draw_rect(r, Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.06 + 0.08 * prog))
			draw_rect(r, Color(_primary_color.r, _primary_color.g, _primary_color.b, (0.45 + 0.40 * prog) * pulse), false, 1.8)

			# Charging beams converging from severed conduit brackets toward center.
			var reach := (r.size.x * 0.46) * (0.25 + 0.75 * prog)
			var cy := r.get_center().y
			draw_line(Vector2(r.position.x, cy), Vector2(r.position.x + reach, cy), Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.78), 2.2)
			draw_line(Vector2(r.end.x, cy), Vector2(r.end.x - reach, cy), Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.78), 2.2)

			draw_rect(left_emitter, steel)
			draw_rect(right_emitter, steel)
			draw_rect(left_emitter, _primary_color, false, 1.2)
			draw_rect(right_emitter, _primary_color, false, 1.2)

			var font := ThemeDB.fallback_font
			if font != null:
				draw_string(font, Vector2(r.position.x, r.position.y + 14.0), "ARC CHARGING", HORIZONTAL_ALIGNMENT_CENTER, int(r.size.x), 8, _primary_color)

		elif _state == HazardState.ACTIVE:
			var spent := _cycle_triggered
			var fill_alpha := 0.04 if spent else (0.11 if _reduced_effects else 0.14)
			var border_alpha := 0.30 if spent else 0.88
			var arc_col := Color(_secondary_color.r, _secondary_color.g, _secondary_color.b, border_alpha)

			draw_rect(r, Color(_secondary_color.r, _secondary_color.g, _secondary_color.b, fill_alpha))
			draw_rect(r, arc_col, false, 1.6 if spent else 2.2)
			draw_rect(left_emitter, steel)
			draw_rect(right_emitter, steel)
			draw_rect(left_emitter, arc_col, false, 1.2)
			draw_rect(right_emitter, arc_col, false, 1.2)

			if not spent:
				var cy := r.get_center().y
				for row_off in [-24.0, 0.0, 24.0]:
					var base_y: float = cy + float(row_off)
					var prev := Vector2(r.position.x + 2.0, base_y)
					var segs := 4 if _reduced_effects else 7
					for seg in range(1, segs + 1):
						var nx := r.position.x + 2.0 + (r.size.x - 4.0) * (float(seg) / float(segs))
						var jitter := 0.0
						if not _reduced_effects and seg < segs:
							jitter = sin(_anim_time * 24.0 + float(seg) * 2.3 + row_off) * 5.0
						var nxt := Vector2(nx, base_y + jitter)
						draw_line(prev, nxt, Color(_secondary_color.r, _secondary_color.g, _secondary_color.b, 0.82), 1.8)
						if not _reduced_effects and row_off == 0.0:
							draw_line(prev, nxt, Color(0.95, 0.99, 1.0, 0.85), 1.0)
						prev = nxt

			var font := ThemeDB.fallback_font
			if font != null:
				var tag := "DISCHARGED" if spent else "ARC ZONE"
				var tag_col := Color(0.65, 0.82, 0.90, 0.72) if spent else _primary_color
				draw_string(font, Vector2(r.position.x, r.position.y + 14.0), tag, HORIZONTAL_ALIGNMENT_CENTER, int(r.size.x), 8, tag_col)

	if not _reduced_effects:
		for burst in _discharge_bursts:
			var b_pos: Vector2 = burst.get("pos", Vector2.ZERO)
			var b_t := clampf(float(burst.get("timer", 0.0)) / BURST_LIFETIME, 0.0, 1.0)
			draw_circle(b_pos, 14.0 * (1.2 - 0.5 * b_t), Color(_secondary_color.r, _secondary_color.g, _secondary_color.b, 0.35 * b_t))
			draw_arc(b_pos, 18.0 * (1.3 - 0.6 * b_t), 0.0, TAU, 16, Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.85 * b_t), 2.0)


func _draw_magnetic_field() -> void:
	var seg_count := 18 if _reduced_effects else 28
	var font := ThemeDB.fallback_font
	var steel := Color(0.14, 0.17, 0.24, 0.92)

	if _state == HazardState.WARNING and _zone_rect.size != Vector2.ZERO:
		var pole := _magnetic_pole_pos
		var prog := 1.0 - clampf(_state_timer / maxf(_warning_duration, 0.01), 0.0, 1.0)
		var pulse := 0.78 if _reduced_effects else (0.55 + 0.45 * sin(_anim_time * 10.0))
		var r_px := _magnetic_field_radius

		draw_circle(pole, r_px, Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.04 + 0.05 * prog))
		draw_arc(pole, r_px, 0.0, TAU, seg_count, Color(_primary_color.r, _primary_color.g, _primary_color.b, (0.42 + 0.35 * prog) * pulse), 1.6)
		draw_arc(pole, r_px * 0.62, 0.0, TAU, seg_count, Color(_secondary_color.r, _secondary_color.g, _secondary_color.b, 0.32 * pulse), 1.2)

		# Directional inward attraction arrows communicating pole & field pull before activation.
		var arrow_dist := r_px * (0.86 - 0.18 * prog)
		for idx in range(4):
			var ang := float(idx) * PI * 0.5 + PI * 0.25
			var radial := Vector2(cos(ang), sin(ang))
			var tip := pole + radial * (arrow_dist - 10.0)
			var tail := pole + radial * arrow_dist
			var perp := Vector2(-radial.y, radial.x) * 4.5
			var arrow_col := Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.72 * pulse)
			draw_line(tail, tip, arrow_col, 1.6)
			draw_line(tip, tip + radial * 5.0 + perp, arrow_col, 1.4)
			draw_line(tip, tip + radial * 5.0 - perp, arrow_col, 1.4)

		draw_circle(pole, 13.0, steel)
		draw_arc(pole, 13.0, 0.0, TAU, 16, _secondary_color, 1.5)
		draw_circle(pole, 6.0, Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.65 + 0.25 * prog))

		if font != null:
			draw_string(font, Vector2(_zone_rect.position.x, _zone_rect.position.y + 12.0), "MAG CHARGING", HORIZONTAL_ALIGNMENT_CENTER, int(_zone_rect.size.x), 8, _primary_color)

	elif _state == HazardState.ACTIVE and _zone_rect.size != Vector2.ZERO:
		var pole := _magnetic_pole_pos
		var r_px := _magnetic_field_radius
		var pulse := 0.80 if _reduced_effects else (0.72 + 0.28 * sin(_anim_time * 7.5))

		draw_circle(pole, r_px, Color(_secondary_color.r, _secondary_color.g, _secondary_color.b, 0.08))
		draw_circle(pole, r_px * 0.56, Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.07))
		draw_arc(pole, r_px, 0.0, TAU, seg_count, Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.72 * pulse), 1.8)

		if not _reduced_effects:
			# Subtle inward-contracting concentric magnetic field rings.
			for ring_idx in range(3):
				var phase := fmod(_anim_time * 1.15 + float(ring_idx) / 3.0, 1.0)
				var ring_r := lerpf(r_px * 0.94, 18.0, phase)
				var ring_alpha := sin(phase * PI) * 0.48
				var ring_col := _secondary_color if ring_idx % 2 == 0 else _primary_color
				draw_arc(pole, ring_r, 0.0, TAU, seg_count, Color(ring_col.r, ring_col.g, ring_col.b, ring_alpha), 1.3)

			# Field-pull vector lines around the magnetic pole.
			for idx in range(6):
				var ang := float(idx) * (TAU / 6.0) + _anim_time * 0.45
				var dir_v := Vector2(cos(ang), sin(ang))
				draw_line(pole + dir_v * (r_px * 0.78), pole + dir_v * (r_px * 0.42), Color(_secondary_color.r, _secondary_color.g, _secondary_color.b, 0.34), 1.2)

		# Curved ball influence cues & tether when ball is inside the active field.
		if _ball_in_zone and _ball != null:
			if not _reduced_effects and _mag_trail_count >= 2:
				for i in range(_mag_trail_count - 1):
					var t0 := float(i + 1) / float(_mag_trail_count)
					var p0 := _mag_trail_points[i]
					var p1 := _mag_trail_points[i + 1]
					draw_line(p0, p1, Color(_secondary_color.r, _secondary_color.g, _secondary_color.b, 0.48 * t0), 3.2 * t0)
					draw_line(p0, p1, Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.62 * t0), 1.5 * t0)
			if _reduced_effects:
				draw_arc(pole, 22.0, 0.0, TAU, 14, Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.78), 1.6)
			else:
				var b_pos := _ball.global_position
				var mid := (b_pos + pole) * 0.5
				var chord := pole - b_pos
				var bend := Vector2(-chord.y, chord.x).normalized() * minf(chord.length() * 0.18, 12.0) if chord.length_squared() > 1.0 else Vector2.ZERO
				draw_line(b_pos, mid + bend, Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.55), 1.6)
				draw_line(mid + bend, pole, Color(_secondary_color.r, _secondary_color.g, _secondary_color.b, 0.65), 1.6)

		# Glowing central magnetic pole coil core.
		draw_circle(pole, 15.0, steel)
		draw_arc(pole, 16.0, 0.0, TAU, 18, _primary_color, 1.8)
		draw_arc(pole, 11.0, 0.0, TAU, 16, _secondary_color, 1.4)
		draw_circle(pole, 6.5, Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.88))

		if font != null:
			draw_string(font, Vector2(_zone_rect.position.x, _zone_rect.position.y + 12.0), "STATIC CLING", HORIZONTAL_ALIGNMENT_CENTER, int(_zone_rect.size.x), 8, _primary_color)

	elif _state == HazardState.RECOVERY and _last_pole_pos != Vector2.ZERO:
		var fade := clampf(_state_timer / maxf(_recovery_duration, 0.01), 0.0, 1.0)
		var recharge_prog := 1.0 - fade
		var pole := _last_pole_pos
		draw_circle(pole, 13.0, Color(steel.r, steel.g, steel.b, 0.55 * fade))
		draw_arc(pole, _magnetic_field_radius * (0.45 + 0.35 * fade), 0.0, TAU, seg_count, Color(_secondary_color.r, _secondary_color.g, _secondary_color.b, 0.22 * fade), 1.2)
		draw_arc(pole, 18.0, -PI * 0.5, -PI * 0.5 + TAU * recharge_prog, 16, Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.42), 1.5)
