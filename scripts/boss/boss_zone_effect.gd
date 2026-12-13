class_name BossZoneEffect
extends Node2D
## Reusable Zone / Terrain hazard node rendered cleanly inside Arena bounds.
## Supports Telegraph warning presentation, Active zone effects, pooled internal
## particle rendering, reduced-effects compliance, and safe ball overlap queries.

const MAX_SPORES: int = 16

var _ability_data: BossAbilityData
var _zone_rect: Rect2 = Rect2()
var _is_telegraph: bool = true
var _phase_progress: float = 0.0
var _reduced_effects: bool = false
var _anim_time: float = 0.0
var _ball_speed_multiplier: float = 1.0
var _paddle_speed_multiplier: float = 1.0
var _zone_style: String = "organic_spores"
var _primary_color: Color = Color(0.24, 0.92, 0.45, 1)
var _secondary_color: Color = Color(0.66, 0.28, 0.96, 1)
var _label_text: String = ""
var _counter_text: String = ""

# Fixed pooled spore coordinates (normalized 0..1 inside _zone_rect) to avoid per-frame allocations.
var _spore_nx: PackedFloat32Array = PackedFloat32Array()
var _spore_ny: PackedFloat32Array = PackedFloat32Array()
var _spore_phase: PackedFloat32Array = PackedFloat32Array()
var _spore_radius: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	_spore_nx.resize(MAX_SPORES)
	_spore_ny.resize(MAX_SPORES)
	_spore_phase.resize(MAX_SPORES)
	_spore_radius.resize(MAX_SPORES)
	for i in range(MAX_SPORES):
		_spore_nx[i] = fmod(float(i * 37 + 13) / 97.0, 0.84) + 0.08
		_spore_ny[i] = fmod(float(i * 53 + 29) / 89.0, 0.84) + 0.08
		_spore_phase[i] = float(i) * 0.72
		_spore_radius[i] = 2.2 + float(i % 3) * 1.1


func configure(ability_data: BossAbilityData, zone_rect: Rect2, reduced_effects: bool = false) -> void:
	_ability_data = ability_data
	_zone_rect = zone_rect
	_reduced_effects = reduced_effects
	_is_telegraph = true
	_phase_progress = 0.0
	_anim_time = 0.0
	_counter_text = ""

	if ability_data != null:
		var params := ability_data.effect_params
		_zone_style = str(params.get("zone_style", "organic_spores"))
		_ball_speed_multiplier = clampf(float(params.get("ball_speed_multiplier", 0.72)), 0.45, 1.65)
		_paddle_speed_multiplier = clampf(float(params.get("paddle_speed_multiplier", 1.0)), 0.5, 1.5)
		if params.get("primary_color", null) is Color:
			_primary_color = params["primary_color"] as Color
		if params.get("secondary_color", null) is Color:
			_secondary_color = params["secondary_color"] as Color
		_label_text = str(params.get("label", ability_data.display_name))
	queue_redraw()


func set_telegraph_state(is_telegraph: bool, progress: float = 0.0, counter_text: String = "") -> void:
	_is_telegraph = is_telegraph
	_phase_progress = clampf(progress, 0.0, 1.0)
	_counter_text = counter_text
	queue_redraw()


func set_reduced_effects(enabled: bool) -> void:
	_reduced_effects = enabled
	queue_redraw()


func is_active_hazard() -> bool:
	return not _is_telegraph


func get_zone_rect() -> Rect2:
	return _zone_rect


func get_ball_speed_multiplier() -> float:
	return _ball_speed_multiplier if not _is_telegraph else 1.0


func get_paddle_speed_multiplier() -> float:
	return _paddle_speed_multiplier if not _is_telegraph else 1.0


func contains_point(world_pos: Vector2, radius: float = 0.0) -> bool:
	if _is_telegraph or _zone_rect.size.x <= 0.0 or _zone_rect.size.y <= 0.0:
		return false
	var expanded := Rect2(
		_zone_rect.position - Vector2(radius, radius),
		_zone_rect.size + Vector2(radius * 2.0, radius * 2.0)
	)
	return expanded.has_point(world_pos)


func step_visual(delta: float) -> void:
	if delta <= 0.0:
		return
	if not _reduced_effects:
		_anim_time += delta
		queue_redraw()


func _draw() -> void:
	if _zone_rect.size.x <= 0.0 or _zone_rect.size.y <= 0.0:
		return

	var r := _zone_rect
	var center := r.get_center()
	var pulse := 0.5 if _reduced_effects else 0.5 + 0.5 * sin(_anim_time * 6.0)

	if _is_telegraph:
		var warn_alpha := 0.14 + 0.14 * pulse
		draw_rect(r, Color(_primary_color.r, _primary_color.g, _primary_color.b, warn_alpha))
		draw_rect(r, Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.65 + 0.3 * pulse), false, 2.0)

		# Corner warning brackets + shrinking target ring for clear mobile readability.
		var corner := 10.0
		var br_col := Color(_secondary_color.r, _secondary_color.g, _secondary_color.b, 0.9)
		draw_line(r.position, r.position + Vector2(corner, 0.0), br_col, 2.5)
		draw_line(r.position, r.position + Vector2(0.0, corner), br_col, 2.5)
		var tr := Vector2(r.end.x, r.position.y)
		draw_line(tr, tr + Vector2(-corner, 0.0), br_col, 2.5)
		draw_line(tr, tr + Vector2(0.0, corner), br_col, 2.5)
		var bl := Vector2(r.position.x, r.end.y)
		draw_line(bl, bl + Vector2(corner, 0.0), br_col, 2.5)
		draw_line(bl, bl + Vector2(0.0, -corner), br_col, 2.5)
		draw_line(r.end, r.end + Vector2(-corner, 0.0), br_col, 2.5)
		draw_line(r.end, r.end + Vector2(0.0, -corner), br_col, 2.5)

		var ring_r := lerpf(minf(r.size.x, r.size.y) * 0.44, 10.0, _phase_progress)
		draw_arc(center, ring_r, 0.0, TAU, 24, Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.85), 2.0)
		draw_circle(center, 4.0, br_col)
		return

	# Active zone presentation (reusable across Zone/Terrain styles).
	draw_rect(r, Color(_secondary_color.r, _secondary_color.g, _secondary_color.b, 0.18))
	draw_rect(r, Color(_primary_color.r, _primary_color.g, _primary_color.b, 0.14))

	# Organic billowing cloud puffs inside zone bounds (clipped visually by keeping radii inside rect).
	var rx := r.size.x * 0.28
	var ry := r.size.y * 0.28
	var puff_r := minf(rx, ry) * 0.92
	var offsets := [
		Vector2(0.0, 0.0),
		Vector2(-rx * 0.65, -ry * 0.55),
		Vector2(rx * 0.65, -ry * 0.45),
		Vector2(-rx * 0.55, ry * 0.55),
		Vector2(rx * 0.6, ry * 0.5),
	]
	for idx in range(offsets.size()):
		var wobble := Vector2.ZERO if _reduced_effects else Vector2(cos(_anim_time * 1.8 + float(idx)) * 3.0, sin(_anim_time * 1.4 + float(idx)) * 3.0)
		var col := _primary_color if idx % 2 == 0 else _secondary_color
		draw_circle(center + offsets[idx] + wobble, puff_r, Color(col.r, col.g, col.b, 0.20))

	var spore_count := 6 if _reduced_effects else MAX_SPORES
	for s in range(spore_count):
		var sx := r.position.x + _spore_nx[s] * r.size.x
		var sy := r.position.y + _spore_ny[s] * r.size.y
		if not _reduced_effects:
			sx += cos(_anim_time * 2.1 + _spore_phase[s]) * 4.0
			sy += sin(_anim_time * 1.9 + _spore_phase[s]) * 4.0
		sx = clampf(sx, r.position.x + 4.0, r.end.x - 4.0)
		sy = clampf(sy, r.position.y + 4.0, r.end.y - 4.0)
		var s_col := _primary_color if s % 3 != 0 else _secondary_color
		draw_circle(Vector2(sx, sy), _spore_radius[s], Color(s_col.r, s_col.g, s_col.b, 0.58))

	# Crisp active perimeter & fade indicator.
	var fade_alpha := 0.72 * (1.0 - _phase_progress * 0.35)
	draw_rect(r, Color(_primary_color.r, _primary_color.g, _primary_color.b, fade_alpha), false, 2.0)

	var font := ThemeDB.fallback_font
	if font != null and not _label_text.is_empty():
		var display := _label_text if _counter_text.is_empty() else "%s · %s" % [_label_text, _counter_text]
		draw_string(font, Vector2(r.position.x + 4.0, r.position.y + 13.0), display, HORIZONTAL_ALIGNMENT_LEFT, int(r.size.x - 8.0), 8, Color(0.92, 0.99, 0.94, 0.9))
