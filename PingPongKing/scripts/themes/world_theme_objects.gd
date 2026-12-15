class_name WorldThemeObjects
extends RefCounted
## Shared procedural renderer for PingPongKing background layers, reusable
## environmental objects/decorations, simulated 2D lighting, and boss aura hooks.
## Draws purely via efficient CanvasItem 2D primitives behind gameplay actors.


static func draw_background_layer(
	canvas: CanvasItem,
	arena_rect: Rect2,
	bg_profile: Dictionary,
	colors: Dictionary,
	anim_time: float,
	quality_tier: int
) -> void:
	if canvas == null:
		return
	var mode := str(bg_profile.get("mode", "none"))
	if mode == "none":
		return

	var hull: Color = bg_profile.get("hull_color", Color(0.0941176, 0.137255, 0.243137, 1))
	var accent_a: Color = colors.get("accent_primary", Color(0.133333, 0.827451, 0.933333, 1))
	var accent_b: Color = colors.get("accent_secondary", Color(0.658824, 0.333333, 0.968627, 1))

	if bool(bg_profile.get("show_hull_apron", true)):
		_draw_outer_hull_apron(canvas, arena_rect, hull, accent_a, accent_b)

	match mode:
		"deep_space":
			var star_n := int(bg_profile.get("star_count", 28))
			if quality_tier == WorldThemeData.QualityTier.REDUCED:
				star_n = mini(star_n, 14)
			var neb_alpha := float(bg_profile.get("nebula_opacity", 0.12))
			_draw_deep_space_backdrop(canvas, arena_rect, hull, accent_a, accent_b, star_n, neb_alpha, anim_time)
		"industrial_bay":
			_draw_metallic_deck_plates(canvas, arena_rect, hull, accent_a, 0.28)
		"energy_nexus":
			_draw_metallic_deck_plates(canvas, arena_rect, hull, accent_a, 0.34)
			var cx := arena_rect.get_center().x
			canvas.draw_line(Vector2(cx, arena_rect.position.y + 12.0), Vector2(cx, arena_rect.end.y - 12.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.12), 4.0)
		"research_bay":
			var step_px := 48 if quality_tier == WorldThemeData.QualityTier.REDUCED else 32
			for gx in range(int(arena_rect.position.x) + 24, int(arena_rect.end.x) - 12, step_px):
				canvas.draw_line(Vector2(float(gx), arena_rect.position.y + 16.0), Vector2(float(gx), arena_rect.end.y - 16.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.10), 1.0)
			for gy in range(int(arena_rect.position.y) + 24, int(arena_rect.end.y) - 12, step_px):
				canvas.draw_line(Vector2(arena_rect.position.x + 16.0, float(gy)), Vector2(arena_rect.end.x - 16.0, float(gy)), Color(accent_a.r, accent_a.g, accent_a.b, 0.10), 1.0)
		"command_deck":
			_draw_metallic_deck_plates(canvas, arena_rect, hull, accent_b, 0.26)
		"sanctum_core":
			_draw_metallic_deck_plates(canvas, arena_rect, hull, accent_a, 0.34)
			canvas.draw_rect(Rect2(arena_rect.position.x + 14.0, arena_rect.position.y + 14.0, arena_rect.size.x - 28.0, arena_rect.size.y - 28.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.18), false, 2.0)
		"power_plant":
			_draw_power_plant_deck(canvas, arena_rect, hull, accent_a, accent_b, quality_tier)
		_:
			_draw_metallic_deck_plates(canvas, arena_rect, hull, accent_a, 0.24)


static func draw_decorations(
	canvas: CanvasItem,
	arena_rect: Rect2,
	decorations: Array,
	hull: Color,
	colors: Dictionary,
	anim_time: float,
	quality_tier: int,
	hazard_state: Dictionary = {}
) -> void:
	if canvas == null or decorations.is_empty():
		return
	var accent_a: Color = colors.get("accent_primary", Color(0.133333, 0.827451, 0.933333, 1))
	var accent_b: Color = colors.get("accent_secondary", Color(0.658824, 0.333333, 0.968627, 1))

	for obj_variant in decorations:
		if not (obj_variant is Dictionary):
			continue
		var obj := obj_variant as Dictionary
		var obj_type := str(obj.get("type", ""))
		match obj_type:
			"starfield_windows":
				_draw_starfield_windows(canvas, arena_rect, hull, accent_a, accent_b, anim_time, obj, quality_tier)
			"landing_runway":
				_draw_landing_runway(canvas, arena_rect, hull, accent_a, anim_time)
			"docking_clamps":
				_draw_docking_clamps(canvas, arena_rect, hull, accent_a)
			"cargo_grating":
				_draw_cargo_grating(canvas, arena_rect, hull, quality_tier)
			"cargo_stacks":
				_draw_cargo_stacks(canvas, arena_rect, hull, accent_a, accent_b, anim_time)
			"energy_conduits":
				_draw_energy_conduits(canvas, arena_rect, hull, accent_a, accent_b, anim_time)
			"cosmic_horizon":
				_draw_cosmic_horizon(canvas, arena_rect, hull, accent_a, accent_b, anim_time)
			"security_turrets":
				_draw_security_turrets(canvas, arena_rect, hull, accent_a, accent_b, anim_time, quality_tier)
			"habitat_alcoves":
				_draw_habitat_alcoves(canvas, arena_rect, hull, accent_a, accent_b, anim_time, quality_tier)
			"cryo_pods":
				_draw_cryo_pods(canvas, arena_rect, hull, accent_a, accent_b, anim_time, quality_tier)
			"reactor_core":
				_draw_reactor_core(canvas, arena_rect, hull, accent_a, accent_b, anim_time, quality_tier)
			"bridge_consoles":
				_draw_bridge_consoles(canvas, arena_rect, hull, accent_a, accent_b, anim_time)
			"alien_throne_dais":
				_draw_alien_throne_dais(canvas, arena_rect, hull, accent_a, accent_b, anim_time)
			"power_generators":
				_draw_power_generators(canvas, arena_rect, hull, accent_a, accent_b, anim_time, obj, quality_tier, hazard_state)
			"power_conduits":
				_draw_power_conduits(canvas, arena_rect, hull, accent_a, accent_b, anim_time, obj, quality_tier, hazard_state)
			"tesla_coils":
				_draw_tesla_coils(canvas, arena_rect, hull, accent_a, accent_b, anim_time, obj, quality_tier, hazard_state)
			"warning_beacons":
				_draw_warning_beacons(canvas, arena_rect, hull, accent_a, accent_b, anim_time, obj)
			"voltberus_chamber":
				_draw_voltberus_chamber(canvas, arena_rect, hull, accent_a, accent_b, anim_time, quality_tier)


static func draw_lighting_layer(
	canvas: CanvasItem,
	arena_rect: Rect2,
	lighting: Dictionary,
	boss_profile: Dictionary,
	anim_time: float,
	quality_tier: int,
	hazard_state: Dictionary = {}
) -> void:
	if canvas == null or not bool(lighting.get("enabled", false)):
		return

	var ambient: Color = lighting.get("ambient_color", Color(0.133333, 0.827451, 0.933333, 1))
	var ambient_alpha := float(lighting.get("ambient_alpha", 0.08))
	var edge_alpha := float(lighting.get("edge_rim_alpha", 0.14))
	var pulse_speed := float(lighting.get("pulse_speed", 1.8))

	# Subtle top & bottom perimeter illumination bands that frame court edges cleanly.
	if edge_alpha > 0.005:
		canvas.draw_rect(Rect2(arena_rect.position.x + 2.0, arena_rect.position.y + 1.0, arena_rect.size.x - 4.0, 14.0), Color(ambient.r, ambient.g, ambient.b, edge_alpha * 0.45))
		canvas.draw_rect(Rect2(arena_rect.position.x + 2.0, arena_rect.end.y - 15.0, arena_rect.size.x - 4.0, 14.0), Color(ambient.r, ambient.g, ambient.b, edge_alpha * 0.45))

	if ambient_alpha > 0.005:
		canvas.draw_rect(arena_rect, Color(ambient.r, ambient.g, ambient.b, ambient_alpha * 0.35))

	var sources: Array = lighting.get("sources", [])
	var max_rings := 1 if quality_tier == WorldThemeData.QualityTier.REDUCED else 3
	for s_variant in sources:
		if not (s_variant is Dictionary):
			continue
		var src := s_variant as Dictionary
		var rel_pos: Vector2 = src.get("rel_pos", Vector2(0.5, 0.5))
		var pos := Vector2(
			arena_rect.position.x + rel_pos.x * arena_rect.size.x,
			arena_rect.position.y + rel_pos.y * arena_rect.size.y
		)
		var base_radius := clampf(float(src.get("radius", 60.0)), 12.0, 170.0)
		var col: Color = src.get("color", ambient)
		var intensity := clampf(float(src.get("intensity", 0.18)), 0.02, 0.45)
		var pulse_amp := clampf(float(src.get("pulse_amp", 0.25)), 0.0, 0.6)
		var phase_off := float(src.get("phase", 0.0))
		var pulse := 1.0 + pulse_amp * sin(anim_time * pulse_speed + phase_off)

		for ring in range(max_rings):
			var frac := float(max_rings - ring) / float(max_rings)
			var r_px := base_radius * frac * (0.95 + 0.05 * pulse)
			var ring_alpha := (intensity / float(max_rings)) * (0.65 + 0.35 * pulse)
			canvas.draw_circle(pos, r_px, Color(col.r, col.g, col.b, ring_alpha))

	if bool(boss_profile.get("enabled", false)):
		_draw_boss_presentation_aura(canvas, arena_rect, boss_profile, anim_time, quality_tier)

	if bool(hazard_state.get("enabled", false)):
		_draw_hazard_lighting_overlay(canvas, arena_rect, hazard_state, anim_time, quality_tier)


static func _draw_boss_presentation_aura(
	canvas: CanvasItem,
	arena_rect: Rect2,
	boss_profile: Dictionary,
	anim_time: float,
	quality_tier: int
) -> void:
	var center := arena_rect.get_center()
	var col_a: Color = boss_profile.get("aura_color", Color(0.85098, 0.27451, 0.937255, 1))
	var col_b: Color = boss_profile.get("secondary_color", Color(0.133333, 0.827451, 0.933333, 1))
	var pulse_speed := float(boss_profile.get("pulse_speed", 2.4))
	var intensity := float(boss_profile.get("aura_intensity", 1.0))
	var pulse := 0.5 + 0.5 * sin(anim_time * pulse_speed)

	# Concentric guardian monolith halo + rotating alien glyphs.
	canvas.draw_arc(center, 90.0 + pulse * 5.0, 0.0, TAU, 36, Color(col_a.r, col_a.g, col_a.b, 0.26 * intensity), 3.0)
	canvas.draw_arc(center, 60.0, 0.0, TAU, 28, Color(col_b.r, col_b.g, col_b.b, 0.28 * intensity), 2.5)
	canvas.draw_circle(center, 24.0 + pulse * 4.0, Color(col_a.r, col_a.g, col_a.b, 0.16 * intensity))

	var orbit_count := int(boss_profile.get("orbit_count", 4))
	if quality_tier == WorldThemeData.QualityTier.REDUCED:
		orbit_count = mini(orbit_count, 2)
	for orb in range(orbit_count):
		var ang := anim_time * 1.35 + float(orb) * (TAU / maxf(float(orbit_count), 1.0))
		var pos := center + Vector2(cos(ang), sin(ang)) * 74.0
		canvas.draw_rect(Rect2(pos.x - 4.0, pos.y - 4.0, 8.0, 8.0), Color(col_b.r, col_b.g, col_b.b, 0.45 * intensity))


static func _draw_outer_hull_apron(canvas: CanvasItem, r: Rect2, hull: Color, accent_a: Color, accent_b: Color) -> void:
	var right_x := r.position.x + r.size.x
	var bottom_y := r.position.y + r.size.y
	for y_step in range(int(r.position.y) + 16, int(bottom_y) - 12, 48):
		canvas.draw_rect(Rect2(2.0, float(y_step), 6.0, 20.0), hull)
		canvas.draw_rect(Rect2(right_x + 4.0, float(y_step), 6.0, 20.0), hull)
		canvas.draw_rect(Rect2(4.0, float(y_step) + 8.0, 2.0, 4.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.55))
		canvas.draw_rect(Rect2(right_x + 6.0, float(y_step) + 8.0, 2.0, 4.0), Color(accent_b.r, accent_b.g, accent_b.b, 0.55))

	var lower_top := bottom_y + 12.0
	canvas.draw_rect(Rect2(12.0, lower_top, r.size.x, 180.0), Color(hull.r, hull.g, hull.b, 0.45))
	canvas.draw_line(Vector2(16.0, lower_top + 4.0), Vector2(right_x - 4.0, lower_top + 4.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.35), 2.0)
	for x_step in range(int(r.position.x) + 12, int(right_x) - 24, 36):
		canvas.draw_rect(Rect2(float(x_step), lower_top + 14.0, 22.0, 10.0), Color(hull.r * 1.15, hull.g * 1.15, hull.b * 1.15, 0.7))
		canvas.draw_rect(Rect2(float(x_step) + 4.0, lower_top + 18.0, 14.0, 2.0), Color(accent_b.r, accent_b.g, accent_b.b, 0.35))


static func _draw_metallic_deck_plates(canvas: CanvasItem, r: Rect2, hull: Color, accent_a: Color, plate_alpha: float) -> void:
	var plate_col := Color(hull.r, hull.g, hull.b, plate_alpha)
	var trim_col := Color(accent_a.r, accent_a.g, accent_a.b, 0.14)
	for x_off in [24.0, 96.0, 196.0, 268.0]:
		canvas.draw_rect(Rect2(r.position.x + x_off, r.position.y + 18.0, 44.0, r.size.y - 36.0), plate_col, false, 1.0)
	canvas.draw_line(Vector2(r.position.x + 16.0, r.get_center().y), Vector2(r.end.x - 16.0, r.get_center().y), trim_col, 1.0)


static func _draw_starfield_band(canvas: CanvasItem, rect: Rect2, accent_a: Color, accent_b: Color, seed_offset: int, star_count: int, anim_time: float) -> void:
	canvas.draw_rect(rect, Color(0.0156863, 0.0235294, 0.0666667, 0.88))
	canvas.draw_rect(rect, Color(accent_a.r, accent_a.g, accent_a.b, 0.24), false, 2.0)
	var w_span := maxi(int(rect.size.x) - 16, 1)
	var h_span := maxi(int(rect.size.y) - 16, 1)
	for i in range(star_count):
		var sx := rect.position.x + 8.0 + float((i * 53 + seed_offset * 17) % w_span)
		var sy := rect.position.y + 8.0 + float((i * 37 + seed_offset * 29) % h_span)
		var twinkle := 0.45 + 0.45 * sin(anim_time * 2.2 + float(i) * 0.9)
		var star_col := Color(0.88, 0.96, 1.0, twinkle) if i % 4 != 0 else Color(accent_b.r, accent_b.g, accent_b.b, twinkle)
		var sz := 2.0 if i % 5 != 0 else 3.0
		canvas.draw_rect(Rect2(sx, sy, sz, sz), star_col)


static func _draw_deep_space_backdrop(
	canvas: CanvasItem,
	r: Rect2,
	hull: Color,
	accent_a: Color,
	accent_b: Color,
	star_count: int,
	neb_alpha: float,
	anim_time: float
) -> void:
	var viewport_rect := Rect2(r.position.x + 18.0, r.position.y + 34.0, r.size.x - 36.0, r.size.y - 68.0)
	_draw_starfield_band(canvas, viewport_rect, accent_b, accent_a, 7, star_count, anim_time)
	if neb_alpha > 0.005:
		canvas.draw_circle(Vector2(r.get_center().x - 56.0, r.get_center().y - 42.0), 86.0, Color(accent_a.r, accent_a.g, accent_a.b, neb_alpha))
		canvas.draw_circle(Vector2(r.get_center().x + 48.0, r.get_center().y + 64.0), 74.0, Color(accent_b.r, accent_b.g, accent_b.b, neb_alpha * 0.85))
	canvas.draw_rect(Rect2(r.position.x + 12.0, r.position.y + 16.0, r.size.x - 24.0, r.size.y - 32.0), Color(hull.r, hull.g, hull.b, 0.25), false, 2.0)


static func _draw_starfield_windows(
	canvas: CanvasItem,
	r: Rect2,
	hull: Color,
	accent_a: Color,
	accent_b: Color,
	anim_time: float,
	obj: Dictionary,
	quality_tier: int
) -> void:
	var style := str(obj.get("layout", "hangar"))
	var stars := 12 if quality_tier == WorldThemeData.QualityTier.REDUCED else 24
	if style == "bridge":
		_draw_starfield_band(canvas, Rect2(r.position.x + 24.0, r.position.y + 20.0, r.size.x - 48.0, 74.0), accent_a, accent_b, 9, stars, anim_time)
		_draw_starfield_band(canvas, Rect2(r.position.x + 24.0, r.end.y - 94.0, r.size.x - 48.0, 74.0), accent_a, accent_b, 10, stars, anim_time)
	else:
		_draw_starfield_band(canvas, Rect2(r.position.x + 28.0, r.position.y + 52.0, r.size.x - 56.0, 92.0), accent_a, accent_b, 1, stars, anim_time)
		_draw_starfield_band(canvas, Rect2(r.position.x + 28.0, r.end.y - 144.0, r.size.x - 56.0, 92.0), accent_a, accent_b, 2, stars, anim_time)
		var cx := r.get_center().x
		for px in [r.position.x + 76.0, cx - 6.0, r.end.x - 88.0]:
			canvas.draw_rect(Rect2(px, r.position.y + 46.0, 12.0, 104.0), Color(hull.r, hull.g, hull.b, 0.85))
			canvas.draw_rect(Rect2(px, r.end.y - 150.0, 12.0, 104.0), Color(hull.r, hull.g, hull.b, 0.85))


static func _draw_landing_runway(canvas: CanvasItem, r: Rect2, hull: Color, accent_a: Color, anim_time: float) -> void:
	var cy := r.get_center().y
	canvas.draw_rect(Rect2(r.position.x + 20.0, cy - 64.0, r.size.x - 40.0, 128.0), Color(hull.r, hull.g, hull.b, 0.38))
	canvas.draw_rect(Rect2(r.position.x + 20.0, cy - 64.0, r.size.x - 40.0, 128.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.2), false, 1.0)
	var active_step := int(floor(anim_time * 3.0)) % 4
	for i in range(4):
		var alpha := 0.48 if i == active_step else 0.14
		var left_beacon_x := r.position.x + 42.0 + float(i) * 32.0
		var right_beacon_x := r.end.x - 50.0 - float(i) * 32.0
		canvas.draw_rect(Rect2(left_beacon_x, cy - 10.0, 8.0, 20.0), Color(accent_a.r, accent_a.g, accent_a.b, alpha))
		canvas.draw_rect(Rect2(right_beacon_x, cy - 10.0, 8.0, 20.0), Color(accent_a.r, accent_a.g, accent_a.b, alpha))


static func _draw_docking_clamps(canvas: CanvasItem, r: Rect2, hull: Color, accent_a: Color) -> void:
	for cx_off in [36.0, 132.0, 204.0, 288.0]:
		canvas.draw_rect(Rect2(r.position.x + cx_off, r.position.y + 2.0, 18.0, 10.0), hull)
		canvas.draw_rect(Rect2(r.position.x + cx_off + 5.0, r.position.y + 4.0, 8.0, 3.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.38))
		canvas.draw_rect(Rect2(r.position.x + cx_off, r.end.y - 12.0, 18.0, 10.0), hull)
		canvas.draw_rect(Rect2(r.position.x + cx_off + 5.0, r.end.y - 7.0, 8.0, 3.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.38))


static func _draw_cargo_grating(canvas: CanvasItem, r: Rect2, hull: Color, quality_tier: int) -> void:
	var grating := Color(hull.r * 1.1, hull.g * 1.1, hull.b * 1.1, 0.36)
	var step_y := 54 if quality_tier == WorldThemeData.QualityTier.REDUCED else 36
	var step_x := 64 if quality_tier == WorldThemeData.QualityTier.REDUCED else 48
	for y_step in range(int(r.position.y) + 32, int(r.end.y) - 24, step_y):
		canvas.draw_line(Vector2(r.position.x + 14.0, float(y_step)), Vector2(r.end.x - 14.0, float(y_step)), grating, 1.0)
	for x_step in range(int(r.position.x) + 32, int(r.end.x) - 24, step_x):
		canvas.draw_line(Vector2(float(x_step), r.position.y + 18.0), Vector2(float(x_step), r.end.y - 18.0), grating, 1.0)


static func _draw_cargo_stacks(canvas: CanvasItem, r: Rect2, hull: Color, accent_a: Color, accent_b: Color, anim_time: float) -> void:
	var crate_positions := [
		Rect2(r.position.x + 28.0, r.position.y + 20.0, 62.0, 34.0),
		Rect2(r.position.x + 98.0, r.position.y + 24.0, 48.0, 30.0),
		Rect2(r.end.x - 146.0, r.position.y + 24.0, 48.0, 30.0),
		Rect2(r.end.x - 90.0, r.position.y + 20.0, 62.0, 34.0),
		Rect2(r.position.x + 28.0, r.end.y - 54.0, 62.0, 34.0),
		Rect2(r.position.x + 98.0, r.end.y - 54.0, 48.0, 30.0),
		Rect2(r.end.x - 146.0, r.end.y - 54.0, 48.0, 30.0),
		Rect2(r.end.x - 90.0, r.end.y - 54.0, 62.0, 34.0),
	]
	for idx in range(crate_positions.size()):
		var box: Rect2 = crate_positions[idx]
		canvas.draw_rect(box, Color(hull.r, hull.g, hull.b, 0.58))
		canvas.draw_rect(box, Color(accent_b.r, accent_b.g, accent_b.b, 0.25), false, 1.0)
		canvas.draw_line(Vector2(box.position.x + 6.0, box.position.y + 6.0), Vector2(box.end.x - 6.0, box.end.y - 6.0), Color(hull.r * 1.4, hull.g * 1.4, hull.b * 1.4, 0.35), 2.0)
		var pulse := 0.48 if (int(floor(anim_time * 2.0)) + idx) % 2 == 0 else 0.16
		canvas.draw_rect(Rect2(box.position.x + 6.0, box.position.y + 6.0, 6.0, 4.0), Color(accent_a.r, accent_a.g, accent_a.b, pulse))

	# Overhead gantry crane rail sliding gently across freight sector.
	var crane_x := r.position.x + 70.0 + (0.5 + 0.5 * sin(anim_time * 0.7)) * (r.size.x - 164.0)
	canvas.draw_rect(Rect2(crane_x, r.get_center().y - 18.0, 24.0, 36.0), Color(hull.r * 1.25, hull.g * 1.25, hull.b * 1.25, 0.32))
	canvas.draw_rect(Rect2(crane_x + 8.0, r.get_center().y - 4.0, 8.0, 8.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.32))

	for sx in range(int(r.position.x) + 12, int(r.end.x) - 16, 24):
		canvas.draw_rect(Rect2(float(sx), r.position.y + 4.0, 12.0, 4.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.35))
		canvas.draw_rect(Rect2(float(sx), r.end.y - 8.0, 12.0, 4.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.35))


static func _draw_energy_conduits(canvas: CanvasItem, r: Rect2, hull: Color, accent_a: Color, accent_b: Color, anim_time: float) -> void:
	var cy := r.get_center().y
	var pipe_hull := Color(hull.r * 1.15, hull.g * 1.15, hull.b * 1.15, 0.72)
	var channel_ys := [r.position.y + 68.0, cy - 86.0, cy + 86.0, r.end.y - 68.0]

	for i in range(channel_ys.size()):
		var py: float = channel_ys[i]
		canvas.draw_rect(Rect2(r.position.x + 12.0, py - 6.0, r.size.x - 24.0, 12.0), pipe_hull)
		var core_col := accent_a if i % 2 == 0 else accent_b
		canvas.draw_rect(Rect2(r.position.x + 16.0, py - 2.0, r.size.x - 32.0, 4.0), Color(core_col.r, core_col.g, core_col.b, 0.30))
		var travel := fmod(anim_time * (95.0 + float(i) * 18.0) + float(i) * 70.0, r.size.x - 44.0)
		var px := r.position.x + 18.0 + travel if i % 2 == 0 else r.end.x - 30.0 - travel
		canvas.draw_rect(Rect2(px, py - 3.0, 14.0, 6.0), Color(core_col.r, core_col.g, core_col.b, 0.58))

	for jx in [r.position.x + 76.0, r.end.x - 84.0]:
		canvas.draw_rect(Rect2(jx, r.position.y + 24.0, 8.0, r.size.y - 48.0), pipe_hull)
		for py in channel_ys:
			canvas.draw_rect(Rect2(jx - 4.0, py - 8.0, 16.0, 16.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.28))
			canvas.draw_rect(Rect2(jx - 4.0, py - 8.0, 16.0, 16.0), Color(accent_b.r, accent_b.g, accent_b.b, 0.45), false, 1.0)


static func _draw_cosmic_horizon(canvas: CanvasItem, r: Rect2, hull: Color, accent_a: Color, accent_b: Color, anim_time: float) -> void:
	var viewport_rect := Rect2(r.position.x + 18.0, r.position.y + 34.0, r.size.x - 36.0, r.size.y - 68.0)
	var planet_center := Vector2(r.end.x - 94.0, r.position.y + 132.0)
	canvas.draw_circle(planet_center, 34.0, Color(0.117647, 0.360784, 0.54902, 0.62))
	canvas.draw_circle(planet_center + Vector2(-8.0, -8.0), 22.0, Color(accent_b.r, accent_b.g, accent_b.b, 0.28))
	canvas.draw_line(planet_center + Vector2(-50.0, 14.0), planet_center + Vector2(50.0, -14.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.48), 3.0)
	canvas.draw_line(planet_center + Vector2(-46.0, 18.0), planet_center + Vector2(46.0, -10.0), Color(accent_b.r, accent_b.g, accent_b.b, 0.30), 2.0)

	# Distant drifting orbital satellite beacon.
	var sat_x := viewport_rect.position.x + 44.0 + fmod(anim_time * 10.0, viewport_rect.size.x - 88.0)
	var sat_y := r.end.y - 118.0
	canvas.draw_rect(Rect2(sat_x - 3.0, sat_y - 3.0, 6.0, 6.0), Color(accent_b.r, accent_b.g, accent_b.b, 0.55))
	canvas.draw_line(Vector2(sat_x - 9.0, sat_y), Vector2(sat_x + 9.0, sat_y), Color(accent_a.r, accent_a.g, accent_a.b, 0.45), 1.5)

	for my in [r.position.y + 164.0, r.end.y - 164.0]:
		canvas.draw_rect(Rect2(viewport_rect.position.x, my - 4.0, viewport_rect.size.x, 8.0), Color(hull.r, hull.g, hull.b, 0.85))
	for mx in [r.position.x + 112.0, r.end.x - 118.0]:
		canvas.draw_rect(Rect2(mx, viewport_rect.position.y, 6.0, viewport_rect.size.y), Color(hull.r, hull.g, hull.b, 0.65))


static func _draw_security_turrets(canvas: CanvasItem, r: Rect2, hull: Color, accent_a: Color, accent_b: Color, anim_time: float, quality_tier: int) -> void:
	var cy := r.get_center().y
	var armor_col := Color(hull.r * 1.15, hull.g * 1.15, hull.b * 1.15, 0.65)
	canvas.draw_rect(Rect2(r.position.x + 16.0, r.position.y + 16.0, r.size.x - 32.0, r.size.y - 32.0), armor_col, false, 3.0)
	for y_rib in [r.position.y + 110.0, cy, r.end.y - 110.0]:
		canvas.draw_line(Vector2(r.position.x + 20.0, y_rib), Vector2(r.end.x - 20.0, y_rib), Color(accent_b.r, accent_b.g, accent_b.b, 0.16), 2.0)

	var strobe_a := 0.58 if int(floor(anim_time * 2.5)) % 2 == 0 else 0.18
	var strobe_b := 0.18 if int(floor(anim_time * 2.5)) % 2 == 0 else 0.58
	var corners := [
		Vector2(r.position.x + 34.0, r.position.y + 34.0),
		Vector2(r.end.x - 54.0, r.position.y + 34.0),
		Vector2(r.position.x + 34.0, r.end.y - 54.0),
		Vector2(r.end.x - 54.0, r.end.y - 54.0),
	]
	for idx in range(corners.size()):
		var c: Vector2 = corners[idx]
		canvas.draw_rect(Rect2(c.x, c.y, 20.0, 20.0), armor_col)
		canvas.draw_rect(Rect2(c.x, c.y, 20.0, 20.0), Color(accent_b.r, accent_b.g, accent_b.b, 0.32), false, 1.0)
		var lamp_alpha := strobe_a if idx % 2 == 0 else strobe_b
		canvas.draw_rect(Rect2(c.x + 6.0, c.y + 6.0, 8.0, 8.0), Color(accent_a.r, accent_a.g, accent_a.b, lamp_alpha))

	if quality_tier != WorldThemeData.QualityTier.REDUCED:
		var scan_y := r.position.y + 56.0 + (0.5 + 0.5 * sin(anim_time * 1.4)) * (r.size.y - 112.0)
		canvas.draw_line(Vector2(r.position.x + 24.0, scan_y), Vector2(r.end.x - 24.0, scan_y), Color(accent_a.r, accent_a.g, accent_a.b, 0.15), 2.0)


static func _draw_habitat_alcoves(canvas: CanvasItem, r: Rect2, hull: Color, accent_a: Color, accent_b: Color, anim_time: float, quality_tier: int) -> void:
	var glow := 0.24 + 0.10 * sin(anim_time * 2.0)
	var step_x := 84 if quality_tier == WorldThemeData.QualityTier.REDUCED else 56
	for x_tile in range(int(r.position.x) + 28, int(r.end.x) - 24, step_x):
		for y_tile in range(int(r.position.y) + 72, int(r.end.y) - 72, 64):
			canvas.draw_rect(Rect2(float(x_tile), float(y_tile), 46.0, 54.0), Color(hull.r, hull.g, hull.b, 0.26))
			canvas.draw_rect(Rect2(float(x_tile), float(y_tile), 46.0, 54.0), Color(accent_b.r, accent_b.g, accent_b.b, 0.14), false, 1.0)

	for dx in [r.position.x + 38.0, r.position.x + 124.0, r.end.x - 164.0, r.end.x - 78.0]:
		canvas.draw_rect(Rect2(dx, r.position.y + 12.0, 40.0, 42.0), Color(hull.r * 1.2, hull.g * 1.2, hull.b * 1.2, 0.65))
		canvas.draw_rect(Rect2(dx + 8.0, r.position.y + 16.0, 24.0, 34.0), Color(accent_a.r, accent_a.g, accent_a.b, glow))
		canvas.draw_rect(Rect2(dx, r.end.y - 54.0, 40.0, 42.0), Color(hull.r * 1.2, hull.g * 1.2, hull.b * 1.2, 0.65))
		canvas.draw_rect(Rect2(dx + 8.0, r.end.y - 50.0, 24.0, 34.0), Color(accent_b.r, accent_b.g, accent_b.b, glow))


static func _draw_cryo_pods(canvas: CanvasItem, r: Rect2, hull: Color, accent_a: Color, accent_b: Color, anim_time: float, quality_tier: int) -> void:
	var pod_rects := [
		Rect2(r.position.x + 48.0, r.position.y + 42.0, 88.0, 118.0),
		Rect2(r.end.x - 136.0, r.end.y - 160.0, 88.0, 118.0),
	]
	var bubble_count := 2 if quality_tier == WorldThemeData.QualityTier.REDUCED else 4
	for p_idx in range(pod_rects.size()):
		var pod: Rect2 = pod_rects[p_idx]
		canvas.draw_rect(pod, Color(hull.r, hull.g, hull.b, 0.45))
		canvas.draw_rect(pod, Color(accent_a.r, accent_a.g, accent_a.b, 0.34), false, 2.0)
		for b in range(bubble_count):
			var rise := fmod(anim_time * 24.0 + float(b) * 26.0 + float(p_idx) * 14.0, pod.size.y - 24.0)
			var bx := pod.position.x + 18.0 + float(b * 16)
			var by := pod.end.y - 12.0 - rise
			canvas.draw_rect(Rect2(bx, by, 6.0, 6.0), Color(accent_b.r, accent_b.g, accent_b.b, 0.35))

	for holo in [
		Rect2(r.end.x - 140.0, r.position.y + 58.0, 96.0, 82.0),
		Rect2(r.position.x + 44.0, r.end.y - 140.0, 96.0, 82.0),
	]:
		canvas.draw_rect(holo, Color(accent_b.r, accent_b.g, accent_b.b, 0.10))
		canvas.draw_rect(holo, Color(accent_a.r, accent_a.g, accent_a.b, 0.28), false, 1.0)
		for bar in range(4):
			var bar_w := 28.0 + 36.0 * (0.5 + 0.5 * sin(anim_time * 2.5 + float(bar)))
			canvas.draw_rect(Rect2(holo.position.x + 12.0, holo.position.y + 16.0 + float(bar * 15), bar_w, 6.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.24))

	canvas.draw_circle(r.get_center(), 46.0, Color(accent_a.r, accent_a.g, accent_a.b, 0.14))


static func _draw_reactor_core(canvas: CanvasItem, r: Rect2, hull: Color, accent_a: Color, accent_b: Color, anim_time: float, quality_tier: int) -> void:
	var center := r.get_center()
	var pulse := 0.5 + 0.5 * sin(anim_time * 3.0)
	for corner in [
		Vector2(r.position.x + 24.0, r.position.y + 24.0),
		Vector2(r.end.x - 24.0, r.position.y + 24.0),
		Vector2(r.position.x + 24.0, r.end.y - 24.0),
		Vector2(r.end.x - 24.0, r.end.y - 24.0),
	]:
		canvas.draw_line(center, corner, Color(hull.r * 1.3, hull.g * 1.3, hull.b * 1.3, 0.72), 8.0)
		canvas.draw_line(center, corner, Color(accent_b.r, accent_b.g, accent_b.b, 0.25 + 0.15 * pulse), 2.0)

	for fx in range(int(r.position.x) + 32, int(r.end.x) - 32, 24):
		canvas.draw_rect(Rect2(float(fx), r.position.y + 8.0, 10.0, 26.0), Color(hull.r, hull.g, hull.b, 0.7))
		canvas.draw_rect(Rect2(float(fx), r.end.y - 34.0, 10.0, 26.0), Color(hull.r, hull.g, hull.b, 0.7))

	canvas.draw_circle(center, 88.0, Color(hull.r, hull.g, hull.b, 0.55))
	canvas.draw_circle(center, 74.0 + pulse * 6.0, Color(accent_b.r, accent_b.g, accent_b.b, 0.20))
	var arc_segs := 18 if quality_tier == WorldThemeData.QualityTier.REDUCED else 32
	canvas.draw_arc(center, 66.0, 0.0, TAU, arc_segs, Color(accent_a.r, accent_a.g, accent_a.b, 0.36), 4.0)
	canvas.draw_arc(center, 44.0, 0.0, TAU, 24, Color(accent_b.r, accent_b.g, accent_b.b, 0.38), 3.0)
	canvas.draw_circle(center, 22.0 + pulse * 4.0, Color(accent_a.r, accent_a.g, accent_a.b, 0.34))


static func _draw_bridge_consoles(canvas: CanvasItem, r: Rect2, hull: Color, accent_a: Color, accent_b: Color, anim_time: float) -> void:
	var center := r.get_center()
	for console_y in [r.position.y + 114.0, r.end.y - 166.0]:
		canvas.draw_rect(Rect2(r.position.x + 32.0, console_y, r.size.x - 64.0, 52.0), Color(hull.r, hull.g, hull.b, 0.62))
		canvas.draw_rect(Rect2(r.position.x + 32.0, console_y, r.size.x - 64.0, 52.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.30), false, 2.0)
		for i in range(6):
			var bar_h := 10.0 + 22.0 * (0.5 + 0.5 * sin(anim_time * 2.8 + float(i) * 1.1))
			var col := accent_a if i % 2 == 0 else accent_b
			canvas.draw_rect(Rect2(r.position.x + 48.0 + float(i * 40), console_y + 42.0 - bar_h, 24.0, bar_h), Color(col.r, col.g, col.b, 0.30))

	canvas.draw_arc(center, 62.0, 0.0, TAU, 28, Color(accent_a.r, accent_a.g, accent_a.b, 0.24), 2.0)
	canvas.draw_arc(center, 46.0, 0.0, TAU, 24, Color(accent_b.r, accent_b.g, accent_b.b, 0.22), 2.0)


static func _draw_alien_throne_dais(canvas: CanvasItem, r: Rect2, hull: Color, accent_a: Color, accent_b: Color, anim_time: float) -> void:
	var center := r.get_center()
	for sx in range(int(r.position.x) + 34, int(r.end.x) - 34, 46):
		canvas.draw_rect(Rect2(float(sx), r.position.y + 6.0, 14.0, 28.0), Color(hull.r, hull.g, hull.b, 0.85))
		canvas.draw_rect(Rect2(float(sx) + 4.0, r.position.y + 10.0, 6.0, 20.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.36))
		canvas.draw_rect(Rect2(float(sx), r.end.y - 34.0, 14.0, 28.0), Color(hull.r, hull.g, hull.b, 0.85))
		canvas.draw_rect(Rect2(float(sx) + 4.0, r.end.y - 30.0, 6.0, 20.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.36))

	for step in range(3):
		var inset := float(step) * 26.0
		var dais := Rect2(center.x + 20.0 + inset, center.y - 130.0 + inset, (r.end.x - center.x - 36.0) - inset, 260.0 - inset * 2.0)
		if dais.size.x > 16.0 and dais.size.y > 16.0:
			canvas.draw_rect(dais, Color(hull.r, hull.g, hull.b, 0.28))
			canvas.draw_rect(dais, Color(accent_a.r, accent_a.g, accent_a.b, 0.24), false, 2.0)

	# Central Ship Core monolith foundation (aura & orbiting nodes drawn by boss presentation hook).
	canvas.draw_circle(center, 96.0, Color(hull.r, hull.g, hull.b, 0.45))
	var inner_pulse := 0.22 + 0.08 * sin(anim_time * 2.2)
	canvas.draw_circle(center, 34.0, Color(accent_b.r, accent_b.g, accent_b.b, inner_pulse))


static func _draw_power_plant_deck(
	canvas: CanvasItem,
	r: Rect2,
	hull: Color,
	accent_a: Color,
	accent_b: Color,
	quality_tier: int
) -> void:
	_draw_metallic_deck_plates(canvas, r, hull, accent_a, 0.34)
	var bus_col := Color(accent_b.r, accent_b.g, accent_b.b, 0.12)
	var rib_col := Color(hull.r * 1.25, hull.g * 1.25, hull.b * 1.25, 0.42)
	var step_y := 72 if quality_tier == WorldThemeData.QualityTier.REDUCED else 48
	for y_line in range(int(r.position.y) + 28, int(r.end.y) - 20, step_y):
		canvas.draw_line(Vector2(r.position.x + 12.0, float(y_line)), Vector2(r.end.x - 12.0, float(y_line)), rib_col, 1.0)
	canvas.draw_rect(Rect2(r.position.x + 10.0, r.position.y + 10.0, r.size.x - 20.0, r.size.y - 20.0), bus_col, false, 1.5)


static func _draw_power_generators(
	canvas: CanvasItem,
	r: Rect2,
	hull: Color,
	accent_a: Color,
	accent_b: Color,
	anim_time: float,
	obj: Dictionary,
	quality_tier: int,
	hazard_state: Dictionary = {}
) -> void:
	var pulse_rate := float(obj.get("pulse_rate", 2.0))
	var active_alpha := float(obj.get("glow_alpha", 0.32))
	var dim_mode := bool(obj.get("brownout", false))
	var haz_name := str(hazard_state.get("state_name", "NORMAL")) if bool(hazard_state.get("enabled", false)) else "NORMAL"
	var ring_col := accent_a
	var core_col := accent_b
	if haz_name == "WARNING":
		var warn_col: Color = hazard_state.get("primary_color", Color(1.0, 0.88, 0.16, 1.0))
		ring_col = warn_col
		core_col = warn_col
		active_alpha = minf(active_alpha + 0.18, 0.72)
		pulse_rate *= 1.8
	elif haz_name == "SURGE":
		var surge_a: Color = hazard_state.get("primary_color", Color(1.0, 0.88, 0.16, 1.0))
		var surge_b: Color = hazard_state.get("secondary_color", Color(0.18, 0.92, 1.0, 1.0))
		ring_col = surge_b
		core_col = surge_a
		active_alpha = minf(active_alpha + 0.30, 0.85)
		pulse_rate *= 2.4

	var turbine_centers := [
		Vector2(r.position.x + 68.0, r.position.y + 74.0),
		Vector2(r.end.x - 68.0, r.position.y + 74.0),
		Vector2(r.position.x + 68.0, r.end.y - 74.0),
		Vector2(r.end.x - 68.0, r.end.y - 74.0),
	]
	for idx in range(turbine_centers.size()):
		var c: Vector2 = turbine_centers[idx]
		var box := Rect2(c.x - 36.0, c.y - 24.0, 72.0, 48.0)
		canvas.draw_rect(box, Color(hull.r, hull.g, hull.b, 0.56))
		canvas.draw_rect(box, Color(core_col.r, core_col.g, core_col.b, 0.36 if haz_name == "SURGE" else 0.22), false, 1.5)
		var phase := 0.5 if quality_tier == WorldThemeData.QualityTier.REDUCED else (0.5 + 0.5 * sin(anim_time * pulse_rate + float(idx) * 0.9))
		if dim_mode and idx % 2 == 1:
			phase *= 0.25
		canvas.draw_circle(c, 16.0, Color(hull.r * 1.25, hull.g * 1.25, hull.b * 1.25, 0.72))
		canvas.draw_arc(c, 15.0, 0.0, TAU, 16 if quality_tier == WorldThemeData.QualityTier.REDUCED else 24, Color(ring_col.r, ring_col.g, ring_col.b, active_alpha * (0.55 + 0.45 * phase)), 2.2 if haz_name == "SURGE" else 2.0)
		canvas.draw_circle(c, 6.0 if haz_name == "SURGE" else 5.5, Color(core_col.r, core_col.g, core_col.b, active_alpha * (0.6 + 0.4 * phase)))


static func _draw_power_conduits(
	canvas: CanvasItem,
	r: Rect2,
	hull: Color,
	accent_a: Color,
	accent_b: Color,
	anim_time: float,
	obj: Dictionary,
	quality_tier: int,
	hazard_state: Dictionary = {}
) -> void:
	var cy := r.get_center().y
	var damaged := bool(obj.get("damaged", false))
	var haz_enabled := bool(hazard_state.get("enabled", false))
	var haz_name := str(hazard_state.get("state_name", "NORMAL")) if haz_enabled else "NORMAL"
	var haz_type := str(hazard_state.get("hazard_type", "")) if haz_enabled else ""
	var haz_zone: Rect2 = hazard_state.get("zone_rect", Rect2()) if haz_enabled else Rect2()
	var haz_primary: Color = hazard_state.get("primary_color", accent_a)
	var haz_secondary: Color = hazard_state.get("secondary_color", accent_b)
	var pipe_hull := Color(hull.r * 1.2, hull.g * 1.2, hull.b * 1.2, 0.68)
	var bus_ys := [r.position.y + 44.0, cy - 110.0, cy + 110.0, r.end.y - 44.0]
	var core_alpha := 0.26
	var packet_speed_mult := 1.0
	var core_height := 4.0
	if haz_name == "WARNING":
		var warn_pulse := 0.75 if quality_tier == WorldThemeData.QualityTier.REDUCED else (0.55 + 0.45 * sin(anim_time * 9.0))
		core_alpha = 0.36 + 0.22 * warn_pulse
		packet_speed_mult = 1.6
	elif haz_name == "SURGE":
		core_alpha = 0.56 if quality_tier == WorldThemeData.QualityTier.REDUCED else 0.68
		packet_speed_mult = 2.4
		core_height = 6.0
	elif haz_name == "ACTIVE":
		core_alpha = 0.48 if quality_tier == WorldThemeData.QualityTier.REDUCED else 0.58
		packet_speed_mult = 1.9
		core_height = 5.0
	elif haz_name == "RECOVERY":
		core_alpha = 0.18
		packet_speed_mult = 0.6

	for i in range(bus_ys.size()):
		var py: float = bus_ys[i]
		var col := accent_a if i % 2 == 0 else accent_b
		var is_targeted_conduit := haz_type == "arc_discharge" and haz_zone.size != Vector2.ZERO and absf(py - haz_zone.get_center().y) <= 24.0
		if haz_name == "WARNING":
			if haz_type != "arc_discharge" or is_targeted_conduit:
				col = haz_primary
		elif haz_name == "SURGE":
			col = haz_secondary if i % 2 == 0 else haz_primary
		elif haz_name == "ACTIVE":
			col = haz_secondary if is_targeted_conduit else accent_b
		elif haz_name == "RECOVERY":
			col = haz_secondary

		if damaged and (i == 1 or i == 2):
			# Split conduit gap representing broken industrial power lines framing the arc zone.
			var seg_w := r.size.x * 0.36
			var left_end_x := r.position.x + 14.0 + seg_w
			var right_start_x := r.end.x - 14.0 - seg_w
			var line_alpha := 0.30
			if is_targeted_conduit and haz_name == "WARNING":
				line_alpha = 0.72 if quality_tier == WorldThemeData.QualityTier.REDUCED else (0.52 + 0.30 * sin(anim_time * 10.0))
			elif is_targeted_conduit and haz_name == "ACTIVE":
				line_alpha = 0.78
			elif haz_name == "RECOVERY":
				line_alpha = 0.18

			canvas.draw_rect(Rect2(r.position.x + 14.0, py - 5.0, seg_w, 10.0), pipe_hull)
			canvas.draw_rect(Rect2(right_start_x, py - 5.0, seg_w, 10.0), pipe_hull)
			canvas.draw_rect(Rect2(r.position.x + 18.0, py - 2.0, seg_w - 6.0, 4.0), Color(col.r, col.g, col.b, line_alpha))
			canvas.draw_rect(Rect2(right_start_x + 2.0, py - 2.0, seg_w - 6.0, 4.0), Color(col.r, col.g, col.b, line_alpha))

			# Severed industrial collar caps at the broken gap ends.
			canvas.draw_rect(Rect2(left_end_x - 5.0, py - 7.0, 6.0, 14.0), Color(hull.r * 1.4, hull.g * 1.4, hull.b * 1.4, 0.85))
			canvas.draw_rect(Rect2(right_start_x - 1.0, py - 7.0, 6.0, 14.0), Color(hull.r * 1.4, hull.g * 1.4, hull.b * 1.4, 0.85))
			if is_targeted_conduit and (haz_name == "WARNING" or haz_name == "ACTIVE"):
				canvas.draw_circle(Vector2(left_end_x + 1.0, py), 4.0, Color(col.r, col.g, col.b, line_alpha))
				canvas.draw_circle(Vector2(right_start_x - 1.0, py), 4.0, Color(col.r, col.g, col.b, line_alpha))
		else:
			canvas.draw_rect(Rect2(r.position.x + 14.0, py - 5.0, r.size.x - 28.0, 10.0), pipe_hull)
			canvas.draw_rect(Rect2(r.position.x + 18.0, py - core_height * 0.5, r.size.x - 36.0, core_height), Color(col.r, col.g, col.b, core_alpha))
			if quality_tier != WorldThemeData.QualityTier.REDUCED:
				var travel := fmod(anim_time * (110.0 + float(i) * 20.0) * packet_speed_mult + float(i) * 60.0, maxf(r.size.x - 52.0, 16.0))
				var px := r.position.x + 20.0 + travel if i % 2 == 0 else r.end.x - 34.0 - travel
				canvas.draw_rect(Rect2(px, py - 3.0, 18.0 if haz_name == "SURGE" else 14.0, 6.0 if haz_name == "SURGE" else 5.0), Color(col.r, col.g, col.b, 0.85 if haz_name == "SURGE" else 0.52))

	if haz_name == "SURGE" and quality_tier != WorldThemeData.QualityTier.REDUCED:
		# Subtle energized conduit junction arcs safely behind paddles and center path.
		for jx in [r.position.x + 76.0, r.end.x - 84.0]:
			canvas.draw_rect(Rect2(jx, r.position.y + 38.0, 6.0, r.size.y - 76.0), pipe_hull)
			canvas.draw_line(Vector2(jx + 3.0, bus_ys[0]), Vector2(jx + 3.0, bus_ys[3]), Color(haz_secondary.r, haz_secondary.g, haz_secondary.b, 0.34), 2.0)
			for py in bus_ys:
				canvas.draw_rect(Rect2(jx - 3.0, py - 7.0, 12.0, 14.0), Color(haz_primary.r, haz_primary.g, haz_primary.b, 0.34))
				canvas.draw_rect(Rect2(jx - 3.0, py - 7.0, 12.0, 14.0), Color(haz_secondary.r, haz_secondary.g, haz_secondary.b, 0.65), false, 1.2)


static func _draw_hazard_lighting_overlay(
	canvas: CanvasItem,
	r: Rect2,
	hazard_state: Dictionary,
	anim_time: float,
	quality_tier: int
) -> void:
	var haz_name := str(hazard_state.get("state_name", "NORMAL"))
	if haz_name != "WARNING" and haz_name != "SURGE" and haz_name != "ACTIVE" and haz_name != "RECOVERY":
		return
	var primary: Color = hazard_state.get("primary_color", Color(1.0, 0.88, 0.16, 1.0))
	var secondary: Color = hazard_state.get("secondary_color", Color(0.18, 0.92, 1.0, 1.0))
	var zone_rect: Rect2 = hazard_state.get("zone_rect", Rect2())
	if haz_name == "WARNING":
		var pulse := 0.72 if quality_tier == WorldThemeData.QualityTier.REDUCED else (0.55 + 0.45 * sin(anim_time * 10.0))
		var strip_alpha := 0.24 * pulse
		canvas.draw_rect(Rect2(r.position.x + 4.0, r.position.y + 2.0, r.size.x - 8.0, 6.0), Color(primary.r, primary.g, primary.b, strip_alpha))
		canvas.draw_rect(Rect2(r.position.x + 4.0, r.end.y - 8.0, r.size.x - 8.0, 6.0), Color(primary.r, primary.g, primary.b, strip_alpha))
	elif haz_name == "SURGE":
		var band_alpha := 0.18 if quality_tier == WorldThemeData.QualityTier.REDUCED else 0.26
		canvas.draw_rect(Rect2(r.position.x + 4.0, r.position.y + 2.0, r.size.x - 8.0, 10.0), Color(secondary.r, secondary.g, secondary.b, band_alpha))
		canvas.draw_rect(Rect2(r.position.x + 4.0, r.end.y - 12.0, r.size.x - 8.0, 10.0), Color(secondary.r, secondary.g, secondary.b, band_alpha))
		canvas.draw_rect(r, Color(primary.r, primary.g, primary.b, 0.04))
		if quality_tier != WorldThemeData.QualityTier.REDUCED:
			# Crisp perimeter arc lines along top/bottom walls keeping ball & paddle paths clear.
			for edge_y in [r.position.y + 8.0, r.end.y - 8.0]:
				var prev := Vector2(r.position.x + 20.0, edge_y)
				for seg in range(1, 9):
					var nx := r.position.x + 20.0 + (r.size.x - 40.0) * (float(seg) / 8.0)
					var jitter := sin(anim_time * 18.0 + float(seg) * 2.1 + edge_y) * 3.5 if seg < 8 else 0.0
					var nxt := Vector2(nx, edge_y + jitter)
					canvas.draw_line(prev, nxt, Color(primary.r, primary.g, primary.b, 0.42), 1.6)
					prev = nxt
	elif haz_name == "ACTIVE":
		var haz_type := str(hazard_state.get("hazard_type", ""))
		var rim_alpha := 0.12 if quality_tier == WorldThemeData.QualityTier.REDUCED else 0.18
		if haz_type == "magnetic_field":
			canvas.draw_rect(Rect2(r.position.x + 4.0, r.position.y + 2.0, r.size.x - 8.0, 7.0), Color(primary.r, primary.g, primary.b, rim_alpha))
			canvas.draw_rect(Rect2(r.position.x + 4.0, r.end.y - 9.0, r.size.x - 8.0, 7.0), Color(secondary.r, secondary.g, secondary.b, rim_alpha))
			if zone_rect.size != Vector2.ZERO:
				var pole_c := zone_rect.get_center()
				canvas.draw_circle(pole_c, zone_rect.size.x * 0.62, Color(secondary.r, secondary.g, secondary.b, 0.06))
				canvas.draw_circle(pole_c, zone_rect.size.x * 0.36, Color(primary.r, primary.g, primary.b, 0.07))
		else:
			canvas.draw_rect(Rect2(r.position.x + 4.0, r.position.y + 2.0, r.size.x - 8.0, 7.0), Color(secondary.r, secondary.g, secondary.b, rim_alpha))
			canvas.draw_rect(Rect2(r.position.x + 4.0, r.end.y - 9.0, r.size.x - 8.0, 7.0), Color(secondary.r, secondary.g, secondary.b, rim_alpha))
			if zone_rect.size != Vector2.ZERO:
				canvas.draw_circle(zone_rect.get_center(), zone_rect.size.x * 0.72, Color(secondary.r, secondary.g, secondary.b, 0.07))
	elif haz_name == "RECOVERY":
		canvas.draw_rect(Rect2(r.position.x + 4.0, r.position.y + 2.0, r.size.x - 8.0, 4.0), Color(secondary.r, secondary.g, secondary.b, 0.08))
		canvas.draw_rect(Rect2(r.position.x + 4.0, r.end.y - 6.0, r.size.x - 8.0, 4.0), Color(secondary.r, secondary.g, secondary.b, 0.08))


static func _draw_tesla_coils(
	canvas: CanvasItem,
	r: Rect2,
	hull: Color,
	accent_a: Color,
	accent_b: Color,
	anim_time: float,
	obj: Dictionary,
	quality_tier: int,
	hazard_state: Dictionary = {}
) -> void:
	var pylons := [
		Vector2(r.position.x + 36.0, r.position.y + 38.0),
		Vector2(r.end.x - 36.0, r.position.y + 38.0),
		Vector2(r.position.x + 36.0, r.end.y - 38.0),
		Vector2(r.end.x - 36.0, r.end.y - 38.0),
	]
	var is_magnetic := bool(obj.get("magnetic", false))
	var haz_name := str(hazard_state.get("state_name", "NORMAL")) if bool(hazard_state.get("enabled", false)) else "NORMAL"
	var haz_type := str(hazard_state.get("hazard_type", ""))
	var haz_primary: Color = hazard_state.get("primary_color", accent_a)
	var haz_secondary: Color = hazard_state.get("secondary_color", accent_b)
	var haz_zone: Rect2 = hazard_state.get("zone_rect", Rect2())

	var pulse_speed := 3.4
	var halo_alpha := 0.24
	var core_alpha := 0.36
	var col_a := accent_a
	var col_b := accent_b
	if haz_type == "magnetic_field":
		if haz_name == "WARNING":
			pulse_speed = 9.0
			halo_alpha = 0.42
			core_alpha = 0.56
			col_a = haz_primary
			col_b = haz_secondary
		elif haz_name == "ACTIVE":
			pulse_speed = 6.2
			halo_alpha = 0.52
			core_alpha = 0.68
			col_a = haz_primary
			col_b = haz_secondary
		elif haz_name == "RECOVERY":
			pulse_speed = 1.6
			halo_alpha = 0.14
			core_alpha = 0.22
			col_a = haz_secondary
			col_b = haz_primary

	var pulse := 0.5 + 0.5 * sin(anim_time * pulse_speed)
	var arc_pts := 12 if quality_tier == WorldThemeData.QualityTier.REDUCED else 20
	var cy := r.get_center().y
	var target_upper := haz_zone.size != Vector2.ZERO and haz_zone.get_center().y < cy
	var target_lower := haz_zone.size != Vector2.ZERO and haz_zone.get_center().y >= cy

	for idx in range(pylons.size()):
		var p: Vector2 = pylons[idx]
		var is_upper := idx < 2
		var is_active_pair := haz_type == "magnetic_field" and (haz_name == "WARNING" or haz_name == "ACTIVE") and ((is_upper and target_upper) or (not is_upper and target_lower))
		var ring_alpha := halo_alpha + (0.20 if is_active_pair else 0.0)
		var dot_alpha := core_alpha + (0.20 if is_active_pair else 0.0)
		if is_magnetic:
			canvas.draw_rect(Rect2(p.x - 18.0, p.y - 18.0, 36.0, 36.0), Color(hull.r * 1.15, hull.g * 1.15, hull.b * 1.15, 0.55))
			canvas.draw_rect(Rect2(p.x - 18.0, p.y - 18.0, 36.0, 36.0), Color(col_b.r, col_b.g, col_b.b, ring_alpha * 0.65), false, 1.2)
		canvas.draw_circle(p, 16.0, Color(hull.r * 1.25, hull.g * 1.25, hull.b * 1.25, 0.72))
		canvas.draw_arc(p, 20.0 + pulse * 3.0, 0.0, TAU, arc_pts, Color(col_b.r, col_b.g, col_b.b, ring_alpha + 0.14 * pulse), 1.6)
		canvas.draw_circle(p, 7.0, Color(col_a.r, col_a.g, col_a.b, dot_alpha + 0.18 * pulse))

	# Subtle cross-pylon arc line at top and bottom perimeter, safely behind gameplay edges.
	if quality_tier != WorldThemeData.QualityTier.REDUCED:
		var shimmer := 0.14 + 0.12 * pulse
		if haz_type == "magnetic_field" and (haz_name == "WARNING" or haz_name == "ACTIVE"):
			var top_a := 0.34 if target_upper else 0.10
			var bot_a := 0.34 if target_lower else 0.10
			canvas.draw_line(pylons[0], pylons[1], Color(col_a.r, col_a.g, col_a.b, top_a), 1.8 if target_upper else 1.2)
			canvas.draw_line(pylons[2], pylons[3], Color(col_b.r, col_b.g, col_b.b, bot_a), 1.8 if target_lower else 1.2)
		else:
			canvas.draw_line(pylons[0], pylons[1], Color(col_a.r, col_a.g, col_a.b, shimmer), 1.5)
			canvas.draw_line(pylons[2], pylons[3], Color(col_b.r, col_b.g, col_b.b, shimmer), 1.5)


static func _draw_warning_beacons(
	canvas: CanvasItem,
	r: Rect2,
	hull: Color,
	accent_a: Color,
	accent_b: Color,
	anim_time: float,
	obj: Dictionary
) -> void:
	var strobe_speed := float(obj.get("strobe_speed", 2.4))
	var step_active := int(floor(anim_time * strobe_speed)) % 2 == 0
	for sx in range(int(r.position.x) + 18, int(r.end.x) - 20, 26):
		canvas.draw_rect(Rect2(float(sx), r.position.y + 3.0, 14.0, 4.0), Color(hull.r * 1.2, hull.g * 1.2, hull.b * 1.2, 0.7))
		canvas.draw_rect(Rect2(float(sx), r.end.y - 7.0, 14.0, 4.0), Color(hull.r * 1.2, hull.g * 1.2, hull.b * 1.2, 0.7))
		var col := accent_a if ((sx / 26) % 2 == 0) == step_active else accent_b
		canvas.draw_rect(Rect2(float(sx) + 2.0, r.position.y + 3.0, 10.0, 3.0), Color(col.r, col.g, col.b, 0.38))
		canvas.draw_rect(Rect2(float(sx) + 2.0, r.end.y - 6.0, 10.0, 3.0), Color(col.r, col.g, col.b, 0.38))


static func _draw_voltberus_chamber(
	canvas: CanvasItem,
	r: Rect2,
	hull: Color,
	accent_a: Color,
	accent_b: Color,
	anim_time: float,
	quality_tier: int
) -> void:
	var center := r.get_center()
	var pulse := 0.5 + 0.5 * sin(anim_time * 2.8)
	# Three-headed guardian containment dais framing AI side cleanly without crossing center path harshly.
	var head_ys := [center.y - 118.0, center.y, center.y + 118.0]
	var right_wall_x := r.end.x - 42.0
	for i in range(head_ys.size()):
		var node_pos := Vector2(right_wall_x, head_ys[i])
		canvas.draw_line(center, node_pos, Color(hull.r * 1.3, hull.g * 1.3, hull.b * 1.3, 0.55), 6.0)
		canvas.draw_line(center, node_pos, Color(accent_a.r, accent_a.g, accent_a.b, 0.22 + 0.12 * pulse), 2.0)
		canvas.draw_circle(node_pos, 18.0, Color(hull.r, hull.g, hull.b, 0.72))
		canvas.draw_arc(node_pos, 20.0, 0.0, TAU, 16 if quality_tier == WorldThemeData.QualityTier.REDUCED else 24, Color(accent_b.r, accent_b.g, accent_b.b, 0.35), 2.0)
		canvas.draw_circle(node_pos, 7.0, Color(accent_a.r, accent_a.g, accent_a.b, 0.42 + 0.16 * pulse))

	canvas.draw_circle(center, 78.0, Color(hull.r, hull.g, hull.b, 0.40))
	canvas.draw_arc(center, 66.0 + pulse * 4.0, 0.0, TAU, 20 if quality_tier == WorldThemeData.QualityTier.REDUCED else 32, Color(accent_a.r, accent_a.g, accent_a.b, 0.28), 3.0)
	canvas.draw_circle(center, 22.0, Color(accent_b.r, accent_b.g, accent_b.b, 0.18 + 0.08 * pulse))
