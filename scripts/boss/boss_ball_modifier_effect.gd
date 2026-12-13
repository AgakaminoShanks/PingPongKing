class_name BossBallModifierEffect
extends Node2D
## Reusable data-driven presentation & crossing-plane node for Boss Ball Modifier abilities.
## Supports Telegraph warning presentation (e.g. three-prong electric emitters + warning line),
## Cast surge, Active non-blocking crossing gate, high-speed segment crossing detection,
## grounded-return counter compatibility, and reduced-effects compliance.

const ARC_SEGMENTS: int = 10

var _ability_data: BossAbilityData
var _modifier_rect: Rect2 = Rect2()
var _rail_x: float = 180.0
var _top_y: float = 100.0
var _bottom_y: float = 616.0
var _half_hit_width: float = 5.0

var _is_telegraph: bool = true
var _is_cast: bool = false
var _is_consumed: bool = false
var _phase_progress: float = 0.0
var _reduced_effects: bool = false
var _anim_time: float = 0.0

var _modifier_type: String = "electric_rail"
var _activation_mode: String = "crossing_gate"
var _ball_speed_multiplier: float = 2.0
var _effect_duration: float = 3.5
var _consume_on_cross: bool = true

var _primary_color: Color = Color(1.0, 0.88, 0.16, 1.0)
var _secondary_color: Color = Color(0.18, 0.92, 1.0, 1.0)
var _steel_color: Color = Color(0.16, 0.21, 0.28, 1.0)
var _spark_color: Color = Color(0.96, 0.99, 1.0, 1.0)
var _label_text: String = ""

var _arc_offsets: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	_arc_offsets.resize(ARC_SEGMENTS + 1)
	for i in range(ARC_SEGMENTS + 1):
		if i == 0 or i == ARC_SEGMENTS:
			_arc_offsets[i] = 0.0
		else:
			_arc_offsets[i] = sin(float(i) * 1.9) * 3.5


func configure(ability_data: BossAbilityData, modifier_rect: Rect2, reduced_effects: bool = false) -> void:
	_ability_data = ability_data
	_modifier_rect = modifier_rect
	_rail_x = modifier_rect.get_center().x
	_top_y = modifier_rect.position.y
	_bottom_y = modifier_rect.end.y
	_half_hit_width = maxf(modifier_rect.size.x * 0.5, 4.0)
	_reduced_effects = reduced_effects

	_is_telegraph = true
	_is_cast = false
	_is_consumed = false
	_phase_progress = 0.0
	_anim_time = 0.0

	if ability_data != null:
		var params := ability_data.effect_params
		_modifier_type = str(params.get("modifier_type", "electric_rail"))
		_activation_mode = str(params.get("activation_mode", "crossing_gate"))
		_ball_speed_multiplier = clampf(float(params.get("ball_speed_multiplier", 2.0)), 0.35, 2.5)
		_effect_duration = clampf(float(params.get("effect_duration", 3.5)), 0.2, 15.0)
		_consume_on_cross = bool(params.get("consume_on_cross", true))
		if params.get("primary_color", null) is Color:
			_primary_color = params["primary_color"] as Color
		if params.get("secondary_color", null) is Color:
			_secondary_color = params["secondary_color"] as Color
		if params.get("steel_color", null) is Color:
			_steel_color = params["steel_color"] as Color
		if params.get("spark_color", null) is Color:
			_spark_color = params["spark_color"] as Color
		_label_text = str(params.get("label", ability_data.display_name))
	queue_redraw()


func set_lifecycle_state(is_telegraph: bool, is_cast: bool, progress: float = 0.0) -> void:
	_is_telegraph = is_telegraph
	_is_cast = is_cast
	_phase_progress = clampf(progress, 0.0, 1.0)
	queue_redraw()


func set_reduced_effects(enabled: bool) -> void:
	_reduced_effects = enabled
	queue_redraw()


func mark_consumed() -> void:
	if _is_consumed:
		return
	_is_consumed = true
	_is_telegraph = false
	_is_cast = false
	_modifier_rect = Rect2()
	visible = false
	set_process(false)
	set_physics_process(false)
	queue_redraw()


func is_telegraph_visible() -> bool:
	return _is_telegraph and not _is_consumed and visible


func is_active_modifier() -> bool:
	return not _is_telegraph and not _is_cast and not _is_consumed and visible


func is_consumed() -> bool:
	return _is_consumed


func get_ability_data() -> BossAbilityData:
	return _ability_data


func get_modifier_rect() -> Rect2:
	return _modifier_rect


func get_rail_x() -> float:
	return _rail_x


func get_modifier_type() -> String:
	return _modifier_type


func get_activation_mode() -> String:
	return _activation_mode


func get_ball_speed_multiplier() -> float:
	return _ball_speed_multiplier if is_active_modifier() else 1.0


func get_effect_duration() -> float:
	return _effect_duration


func should_consume_on_cross() -> bool:
	return _consume_on_cross


func get_primary_color() -> Color:
	return _primary_color


func get_secondary_color() -> Color:
	return _secondary_color


func check_segment_crossing(prev_pos: Vector2, curr_pos: Vector2, ball_radius: float = 5.0) -> bool:
	if not is_active_modifier() or _modifier_rect.size.y <= 0.0:
		return false

	var min_y := _top_y - ball_radius
	var max_y := _bottom_y + ball_radius
	var dx := curr_pos.x - prev_pos.x

	# 1. Exact horizontal crossing of the vertical plane x = _rail_x in either direction.
	var prev_offset := prev_pos.x - _rail_x
	var curr_offset := curr_pos.x - _rail_x
	var crossed_plane := (
		(prev_offset < 0.0 and curr_offset >= 0.0)
		or (prev_offset > 0.0 and curr_offset <= 0.0)
	)
	if crossed_plane:
		var t := clampf((_rail_x - prev_pos.x) / dx, 0.0, 1.0) if absf(dx) > 0.0001 else 0.5
		var cross_y := lerpf(prev_pos.y, curr_pos.y, t)
		if cross_y >= min_y and cross_y <= max_y:
			return true

	# 2. Direct overlap fallback if ball is placed on or touches the active rail band.
	if absf(curr_offset) <= _half_hit_width + ball_radius:
		if curr_pos.y >= min_y and curr_pos.y <= max_y:
			return true

	return false


func step_visual(delta: float) -> void:
	if delta <= 0.0:
		return
	if not _reduced_effects:
		_anim_time += delta
		for i in range(1, ARC_SEGMENTS):
			_arc_offsets[i] = sin(_anim_time * 28.0 + float(i) * 2.1) * 4.0 + cos(_anim_time * 19.0 + float(i) * 1.3) * 1.8
		queue_redraw()


func _draw() -> void:
	if _is_consumed or _modifier_rect.size.y <= 0.0:
		return

	var span := _bottom_y - _top_y
	var intensity := 0.5 if _reduced_effects else 0.5 + 0.5 * sin(_anim_time * 18.0)

	if _is_telegraph:
		# Faint, clearly visible vertical warning rail line so players can read exact rail placement.
		var warn_alpha := lerpf(0.28, 0.65, _phase_progress)
		draw_line(
			Vector2(_rail_x, _top_y + 10.0),
			Vector2(_rail_x, _bottom_y - 10.0),
			Color(_primary_color.r, _primary_color.g, _primary_color.b, warn_alpha * 0.45),
			maxf(_half_hit_width * 1.4, 6.0)
		)
		var dash_count := 14
		var dash_step := span / float(dash_count)
		for d in range(dash_count):
			if d % 2 == 0:
				var y0 := _top_y + float(d) * dash_step
				var y1 := minf(y0 + dash_step * 0.62, _bottom_y)
				draw_line(Vector2(_rail_x, y0), Vector2(_rail_x, y1), Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.72 + 0.25 * _phase_progress), 2.0)

		_draw_three_prong_emitter(_top_y, 1.0, true, _phase_progress, intensity)
		_draw_three_prong_emitter(_bottom_y, -1.0, true, _phase_progress, intensity)

		var font := ThemeDB.fallback_font
		if font != null:
			draw_string(font, Vector2(_rail_x - 36.0, _top_y + 26.0), "RAIL CHARGING", HORIZONTAL_ALIGNMENT_CENTER, 72, 8, _primary_color)
		return

	if _is_cast:
		# Crisp surge transition from yellow charge into crackling rail.
		draw_line(Vector2(_rail_x, _top_y), Vector2(_rail_x, _bottom_y), Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.65), _half_hit_width * 2.0)
		draw_line(Vector2(_rail_x, _top_y), Vector2(_rail_x, _bottom_y), _spark_color, 2.5)
		_draw_three_prong_emitter(_top_y, 1.0, false, 1.0, intensity)
		_draw_three_prong_emitter(_bottom_y, -1.0, false, 1.0, intensity)
		return

	# Active crackling electric rail (yellow outer energy, cyan/white crackling core, dark steel three-prong mounts).
	draw_line(
		Vector2(_rail_x, _top_y),
		Vector2(_rail_x, _bottom_y),
		Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.26 + 0.14 * intensity),
		maxf(_half_hit_width * 2.4, 12.0)
	)
	draw_line(
		Vector2(_rail_x, _top_y),
		Vector2(_rail_x, _bottom_y),
		Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.85),
		3.0
	)

	var seg_h := span / float(ARC_SEGMENTS)
	for i in range(ARC_SEGMENTS):
		var y0: float = _top_y + float(i) * seg_h
		var y1: float = _top_y + float(i + 1) * seg_h
		var ox0: float = 0.0
		var ox1: float = 0.0
		if not _reduced_effects:
			ox0 = _arc_offsets[i]
			ox1 = _arc_offsets[i + 1]
		var p0 := Vector2(_rail_x + ox0, y0)
		var p1 := Vector2(_rail_x + ox1, y1)
		draw_line(p0, p1, Color(_secondary_color.r, _secondary_color.g, _secondary_color.b, 0.88), 2.0)
		if not _reduced_effects and i % 2 == 0:
			draw_line(p0, p1, Color(_spark_color.r, _spark_color.g, _spark_color.b, 0.92), 1.1)

	_draw_three_prong_emitter(_top_y, 1.0, false, 1.0, intensity)
	_draw_three_prong_emitter(_bottom_y, -1.0, false, 1.0, intensity)

	var active_font := ThemeDB.fallback_font
	if active_font != null and not _label_text.is_empty():
		draw_string(active_font, Vector2(_rail_x - 42.0, _top_y + 24.0), _label_text, HORIZONTAL_ALIGNMENT_CENTER, 84, 8, _spark_color)


func _draw_three_prong_emitter(base_y: float, inward_dir_y: float, is_telegraph: bool, progress: float, intensity: float) -> void:
	# Dark steel mounting block anchored cleanly at top/bottom arena wall.
	var mount_h: float = 8.0
	var mount_y: float = base_y
	if inward_dir_y <= 0.0:
		mount_y = base_y - mount_h
	var mount_rect := Rect2(_rail_x - 13.0, mount_y, 26.0, mount_h)
	draw_rect(mount_rect, _steel_color)
	draw_rect(mount_rect, Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.7), false, 1.2)

	# Three electric prongs: left, center, right.
	var prong_offsets: Array[float] = [-8.0, 0.0, 8.0]
	var prong_extra: float = 5.0
	if is_telegraph:
		prong_extra = 4.0 * progress
	var prong_len: float = 8.0 + prong_extra
	var tip_y: float = base_y + inward_dir_y * (mount_h + prong_len)

	for idx in range(prong_offsets.size()):
		var offset_x: float = prong_offsets[idx]
		var px: float = _rail_x + offset_x
		var start_p := Vector2(px, base_y + inward_dir_y * mount_h)

		var end_x: float = px
		var end_y: float = tip_y
		if idx != 1:
			end_x = _rail_x + offset_x * 0.65
			end_y = tip_y - inward_dir_y * 2.0
		var end_p := Vector2(end_x, end_y)

		var prong_col: Color = _primary_color
		if is_telegraph and idx != 1:
			prong_col = Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.85)
		draw_line(start_p, end_p, prong_col, 2.2)

		var tip_radius: float = 2.0
		if not _reduced_effects:
			tip_radius += 0.6 * intensity
		var tip_col: Color = _primary_color
		if not is_telegraph or progress > 0.65:
			tip_col = _spark_color
		draw_circle(end_p, tip_radius, tip_col)

	# Intensifying electrical arcs across the three prongs during telegraph/active.
	if is_telegraph and (progress > 0.25 or not _reduced_effects):
		var arc_alpha: float = clampf(0.35 + 0.65 * progress, 0.0, 1.0)
		var arc_y: float = base_y + inward_dir_y * (mount_h + prong_len * 0.72)
		var arc_dip: float = 2.5
		if not _reduced_effects:
			arc_dip = 3.5 * intensity
		var arc_mid := Vector2(_rail_x, arc_y + inward_dir_y * arc_dip)
		draw_line(Vector2(_rail_x - 6.0, arc_y), arc_mid, Color(_spark_color.r, _spark_color.g, _spark_color.b, arc_alpha), 1.4)
		draw_line(arc_mid, Vector2(_rail_x + 6.0, arc_y), Color(_primary_color.r, _primary_color.g, _primary_color.b, arc_alpha), 1.4)
