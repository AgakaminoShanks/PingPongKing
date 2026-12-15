class_name EnvironmentHazardManager
extends Node2D
## Reusable data-driven runtime coordinator for timed arena environmental hazards.
## Executes NORMAL -> WARNING -> ACTIVE (or SURGE) -> RECOVERY -> NORMAL cycles strictly
## during active play, supporting both speed-based hazards (power_grid_surge) and
## spatial trajectory hazards (arc_discharge) without colliding with other modifiers.

signal hazard_state_changed(state_name: String, status_info: Dictionary)
signal surge_started(cycle_number: int, multiplier: float)
signal surge_ended(cycle_number: int)
signal hazard_activated(hazard_type: String, cycle_number: int, zone_rect: Rect2)
signal hazard_deactivated(hazard_type: String, cycle_number: int)
signal arc_deflected(contact_pos: Vector2, new_direction: Vector2, cycle_number: int)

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
const MIN_PADDLE_CLEARANCE_X: float = 48.0
const MIN_WALL_CLEARANCE_Y: float = 20.0
const TRANSITION_EPSILON: float = 0.0001
const BURST_LIFETIME: float = 0.35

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

var _state: HazardState = HazardState.NORMAL
var _state_timer: float = 0.0
var _cycle_count: int = 0
var _zone_rect: Rect2 = Rect2()
var _cycle_triggered: bool = false
var _ball_in_zone: bool = false
var _prev_ball_pos: Vector2 = Vector2.ZERO
var _has_prev_ball_pos: bool = false
var _anim_time: float = 0.0
var _discharge_bursts: Array[Dictionary] = []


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
	_display_name = str(config.get("display_name", "ARC DISCHARGE" if _hazard_type == "arc_discharge" else "POWER GRID SURGE"))
	_initial_delay = maxf(float(config.get("initial_delay", DEFAULT_INITIAL_DELAY)), 0.5)
	_warning_duration = maxf(float(config.get("warning_duration", DEFAULT_WARNING_DURATION)), 0.2)
	_active_duration = maxf(float(config.get("active_duration", config.get("surge_duration", DEFAULT_ACTIVE_DURATION))), 0.2)
	_recovery_duration = maxf(float(config.get("recovery_duration", DEFAULT_RECOVERY_DURATION)), 0.5)
	var default_mult := 1.0 if _hazard_type == "arc_discharge" else DEFAULT_SURGE_MULTIPLIER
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

	var p_col: Variant = config.get("primary_color", Color(1.0, 0.88, 0.16, 1.0))
	_primary_color = p_col as Color if p_col is Color else Color(1.0, 0.88, 0.16, 1.0)
	var s_col: Variant = config.get("secondary_color", Color(0.18, 0.92, 1.0, 1.0))
	_secondary_color = s_col as Color if s_col is Color else Color(0.18, 0.92, 1.0, 1.0)

	_paused = false
	_cycle_count = 0
	_zone_rect = Rect2()
	_cycle_triggered = false
	_ball_in_zone = false
	_has_prev_ball_pos = false
	_anim_time = 0.0
	_discharge_bursts.clear()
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
	_cycle_triggered = false
	_ball_in_zone = false
	_has_prev_ball_pos = false
	_anim_time = 0.0
	_discharge_bursts.clear()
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


func is_zone_discharged() -> bool:
	return _cycle_triggered


func is_ball_in_zone() -> bool:
	return _ball_in_zone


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
		"zone_discharged": _cycle_triggered,
	}


func on_point_scored() -> void:
	if not _enabled:
		return
	_cycle_triggered = false
	_ball_in_zone = false
	_has_prev_ball_pos = false
	_discharge_bursts.clear()
	if _state == HazardState.ACTIVE:
		var cycle_idx := _cycle_count
		_zone_rect = Rect2()
		if _hazard_type == "power_grid_surge" and _ball != null:
			_ball.reset_environment_modifier()
		if _hazard_type == "power_grid_surge":
			surge_ended.emit(cycle_idx)
		hazard_deactivated.emit(_hazard_type, cycle_idx)
		_enter_state(HazardState.RECOVERY, _recovery_duration)
	elif _state == HazardState.WARNING:
		_zone_rect = Rect2()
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
		return

	_anim_time += delta
	_step_bursts(delta)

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

	if _hazard_type == "arc_discharge":
		_evaluate_arc_discharge()

	_sync_theme_visuals()
	if _hazard_type == "arc_discharge" and (_state == HazardState.WARNING or _state == HazardState.ACTIVE or not _discharge_bursts.is_empty()):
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
		_ball_in_zone = false
		_zone_rect = _compute_zone_rect(_cycle_count) if _hazard_type == "arc_discharge" else Rect2()
		if _hazard_type == "power_grid_surge" and _ball != null:
			_ball.reset_environment_modifier()
		_sync_theme_visuals()
		hazard_state_changed.emit(get_state_name(), get_status_dict())
		queue_redraw()
		return

	if new_state == HazardState.ACTIVE:
		if _hazard_type == "arc_discharge" and _zone_rect.size == Vector2.ZERO:
			_zone_rect = _compute_zone_rect(_cycle_count)
		_cycle_count += 1
		_cycle_triggered = false
		_ball_in_zone = false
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
	_cycle_triggered = false
	_ball_in_zone = false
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
	if not _enabled or _hazard_type != "arc_discharge":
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
