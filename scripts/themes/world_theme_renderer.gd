class_name WorldThemeRenderer
extends Node2D
## Lightweight, reusable procedural pixel-art environment renderer for PongMatch.
## Renders layered spacecraft/world visuals strictly behind gameplay actors and walls
## without modifying arena coordinates, collision shapes, or touch input handling.

const ANIMATION_REDRAW_INTERVAL: float = 0.05

var _theme_id: String = WorldThemeCatalog.QUICK_MATCH_THEME_ID
var _environment_id: String = WorldThemeCatalog.QUICK_MATCH_ENV_ID
var _variant_key: String = "none"
var _arena_rect: Rect2 = Rect2(12.0, 100.0, 336.0, 516.0)
var _colors: Dictionary = {}
var _hull_color: Color = Color(0.0941176, 0.137255, 0.243137, 1)
var _animated: bool = false
var _animation_enabled: bool = true
var _anim_time: float = 0.0
var _redraw_timer: float = 0.0


func _ready() -> void:
	set_process(_animated and _animation_enabled)


func apply_theme(theme_data: WorldThemeData, environment_id: String, arena_rect: Rect2) -> void:
	_arena_rect = arena_rect
	if theme_data == null:
		_theme_id = WorldThemeCatalog.QUICK_MATCH_THEME_ID
		_environment_id = WorldThemeCatalog.QUICK_MATCH_ENV_ID
		_variant_key = "none"
		_animated = false
		visible = false
		set_process(false)
		queue_redraw()
		return

	_theme_id = theme_data.theme_id
	var resolved_env_id := environment_id
	if not theme_data.has_environment(resolved_env_id):
		var env_ids := theme_data.get_environment_ids()
		resolved_env_id = env_ids[0] if not env_ids.is_empty() else WorldThemeCatalog.QUICK_MATCH_ENV_ID
	var env := theme_data.get_environment_config(resolved_env_id)
	_environment_id = str(env.get("id", resolved_env_id))
	_variant_key = str(env.get("variant", "none"))
	_animated = bool(env.get("animated", false))
	_colors = theme_data.resolve_colors_for_environment(_environment_id)
	_hull_color = env.get("hull_color", Color(0.0941176, 0.137255, 0.243137, 1))
	_anim_time = 0.0
	_redraw_timer = 0.0

	var should_render := _variant_key != "none"
	visible = should_render
	set_process(should_render and _animated and _animation_enabled)
	queue_redraw()


func set_animation_enabled(enabled: bool) -> void:
	_animation_enabled = enabled
	set_process(visible and _animated and _animation_enabled)


func get_active_theme_id() -> String:
	return _theme_id


func get_active_environment_id() -> String:
	return _environment_id


func get_active_variant_key() -> String:
	return _variant_key


func is_animated() -> bool:
	return _animated


func _process(delta: float) -> void:
	if not visible or not _animated or not _animation_enabled:
		return
	_anim_time += delta
	_redraw_timer += delta
	if _redraw_timer >= ANIMATION_REDRAW_INTERVAL:
		_redraw_timer = 0.0
		queue_redraw()


func _draw() -> void:
	if not visible or _variant_key == "none":
		return

	var accent_a: Color = _colors.get("accent_primary", Color(0.133333, 0.827451, 0.933333, 1))
	var accent_b: Color = _colors.get("accent_secondary", Color(0.658824, 0.333333, 0.968627, 1))
	var hull := _hull_color

	_draw_outer_hull_apron(hull, accent_a, accent_b)

	match _variant_key:
		"docking_bay":
			_draw_docking_bay(hull, accent_a, accent_b)
		"cargo_sector":
			_draw_cargo_sector(hull, accent_a, accent_b)
		"energy_conduits":
			_draw_energy_conduits(hull, accent_a, accent_b)
		"observation_deck":
			_draw_observation_deck(hull, accent_a, accent_b)
		"security_chamber":
			_draw_security_chamber(hull, accent_a, accent_b)
		"crew_quarters":
			_draw_crew_quarters(hull, accent_a, accent_b)
		"research_lab":
			_draw_research_lab(hull, accent_a, accent_b)
		"reactor_core":
			_draw_reactor_core(hull, accent_a, accent_b)
		"command_bridge":
			_draw_command_bridge(hull, accent_a, accent_b)
		"alien_throne":
			_draw_alien_throne(hull, accent_a, accent_b)
		_:
			_draw_metallic_deck_plates(hull, accent_a)


func _draw_outer_hull_apron(hull: Color, accent_a: Color, accent_b: Color) -> void:
	var r := _arena_rect
	var left_x := r.position.x
	var right_x := r.position.x + r.size.x
	var bottom_y := r.position.y + r.size.y

	# Side bulkhead armor ribs framing the court edges.
	for y_step in range(int(r.position.y) + 16, int(bottom_y) - 12, 48):
		draw_rect(Rect2(2.0, float(y_step), 6.0, 20.0), hull)
		draw_rect(Rect2(right_x + 4.0, float(y_step), 6.0, 20.0), hull)
		draw_rect(Rect2(4.0, float(y_step) + 8.0, 2.0, 4.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.55))
		draw_rect(Rect2(right_x + 6.0, float(y_step) + 8.0, 2.0, 4.0), Color(accent_b.r, accent_b.g, accent_b.b, 0.55))

	# Lower hull apron below bottom wall (adds spaceship deck framing on 360x640 and tall 360x800).
	var lower_top := bottom_y + 12.0
	draw_rect(Rect2(12.0, lower_top, r.size.x, 180.0), Color(hull.r, hull.g, hull.b, 0.45))
	draw_line(Vector2(16.0, lower_top + 4.0), Vector2(right_x - 4.0, lower_top + 4.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.35), 2.0)
	for x_step in range(int(left_x) + 12, int(right_x) - 24, 36):
		draw_rect(Rect2(float(x_step), lower_top + 14.0, 22.0, 10.0), Color(hull.r * 1.15, hull.g * 1.15, hull.b * 1.15, 0.7))
		draw_rect(Rect2(float(x_step) + 4.0, lower_top + 18.0, 14.0, 2.0), Color(accent_b.r, accent_b.g, accent_b.b, 0.35))


func _draw_metallic_deck_plates(hull: Color, accent_a: Color) -> void:
	var r := _arena_rect
	var plate_col := Color(hull.r, hull.g, hull.b, 0.32)
	var trim_col := Color(accent_a.r, accent_a.g, accent_a.b, 0.16)
	for x_off in [24.0, 96.0, 196.0, 268.0]:
		draw_rect(Rect2(r.position.x + x_off, r.position.y + 18.0, 44.0, r.size.y - 36.0), plate_col, false, 1.0)
	draw_line(Vector2(r.position.x + 16.0, r.get_center().y), Vector2(r.end.x - 16.0, r.get_center().y), trim_col, 1.0)


func _draw_starfield_band(rect: Rect2, accent_a: Color, accent_b: Color, seed_offset: int) -> void:
	draw_rect(rect, Color(0.0156863, 0.0235294, 0.0666667, 0.88))
	draw_rect(rect, Color(accent_a.r, accent_a.g, accent_a.b, 0.22), false, 2.0)
	for i in range(28):
		var sx := rect.position.x + 8.0 + float(((i * 53 + seed_offset * 17) % maxi(int(rect.size.x) - 16, 1)))
		var sy := rect.position.y + 8.0 + float(((i * 37 + seed_offset * 29) % maxi(int(rect.size.y) - 16, 1)))
		var twinkle := 0.45 + 0.45 * sin(_anim_time * 2.2 + float(i) * 0.9)
		var star_col := Color(0.88, 0.96, 1.0, twinkle) if i % 4 != 0 else Color(accent_b.r, accent_b.g, accent_b.b, twinkle)
		var sz := 2.0 if i % 5 != 0 else 3.0
		draw_rect(Rect2(sx, sy, sz, sz), star_col)


func _draw_docking_bay(hull: Color, accent_a: Color, accent_b: Color) -> void:
	var r := _arena_rect
	var cx := r.get_center().x
	var cy := r.get_center().y

	# Twin hangar airlock viewports showing space behind reinforced bay mullions.
	_draw_starfield_band(Rect2(r.position.x + 28.0, r.position.y + 52.0, r.size.x - 56.0, 92.0), accent_a, accent_b, 1)
	_draw_starfield_band(Rect2(r.position.x + 28.0, r.end.y - 144.0, r.size.x - 56.0, 92.0), accent_a, accent_b, 2)

	# Heavy vertical gantry pillars framing airlock bays.
	for px in [r.position.x + 76.0, cx - 6.0, r.end.x - 88.0]:
		draw_rect(Rect2(px, r.position.y + 46.0, 12.0, 104.0), Color(hull.r, hull.g, hull.b, 0.85))
		draw_rect(Rect2(px, r.end.y - 150.0, 12.0, 104.0), Color(hull.r, hull.g, hull.b, 0.85))

	# Hangar landing deck pad & animated docking runway chevrons.
	draw_rect(Rect2(r.position.x + 20.0, cy - 64.0, r.size.x - 40.0, 128.0), Color(hull.r, hull.g, hull.b, 0.38))
	draw_rect(Rect2(r.position.x + 20.0, cy - 64.0, r.size.x - 40.0, 128.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.2), false, 1.0)

	var active_step := int(floor(_anim_time * 3.0)) % 4
	for i in range(4):
		var alpha := 0.42 if i == active_step else 0.14
		var left_beacon_x := r.position.x + 42.0 + float(i) * 32.0
		var right_beacon_x := r.end.x - 50.0 - float(i) * 32.0
		draw_rect(Rect2(left_beacon_x, cy - 10.0, 8.0, 20.0), Color(accent_a.r, accent_a.g, accent_a.b, alpha))
		draw_rect(Rect2(right_beacon_x, cy - 10.0, 8.0, 20.0), Color(accent_a.r, accent_a.g, accent_a.b, alpha))

	# Top/bottom docking clamp teeth along court borders.
	for cx_off in [36.0, 132.0, 204.0, 288.0]:
		draw_rect(Rect2(r.position.x + cx_off, r.position.y + 2.0, 18.0, 10.0), hull)
		draw_rect(Rect2(r.position.x + cx_off, r.end.y - 12.0, 18.0, 10.0), hull)


func _draw_cargo_sector(hull: Color, accent_a: Color, accent_b: Color) -> void:
	var r := _arena_rect
	var grating := Color(hull.r * 1.1, hull.g * 1.1, hull.b * 1.1, 0.36)

	# Industrial floor grating & walkway tracks.
	for y_step in range(int(r.position.y) + 32, int(r.end.y) - 24, 36):
		draw_line(Vector2(r.position.x + 14.0, float(y_step)), Vector2(r.end.x - 14.0, float(y_step)), grating, 1.0)
	for x_step in range(int(r.position.x) + 32, int(r.end.x) - 24, 48):
		draw_line(Vector2(float(x_step), r.position.y + 18.0), Vector2(float(x_step), r.end.y - 18.0), grating, 1.0)

	# Stacked metallic cargo container silhouettes along top and bottom freight bays.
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
		draw_rect(box, Color(hull.r, hull.g, hull.b, 0.55))
		draw_rect(box, Color(accent_b.r, accent_b.g, accent_b.b, 0.25), false, 1.0)
		draw_line(Vector2(box.position.x + 6.0, box.position.y + 6.0), Vector2(box.end.x - 6.0, box.end.y - 6.0), Color(hull.r * 1.4, hull.g * 1.4, hull.b * 1.4, 0.35), 2.0)
		var pulse := 0.45 if (int(floor(_anim_time * 2.0)) + idx) % 2 == 0 else 0.16
		draw_rect(Rect2(box.position.x + 6.0, box.position.y + 6.0, 6.0, 4.0), Color(accent_a.r, accent_a.g, accent_a.b, pulse))

	# Amber industrial warning strips along outer top/bottom cargo rail edges.
	for sx in range(int(r.position.x) + 12, int(r.end.x) - 16, 24):
		draw_rect(Rect2(float(sx), r.position.y + 4.0, 12.0, 4.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.35))
		draw_rect(Rect2(float(sx), r.end.y - 8.0, 12.0, 4.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.35))


func _draw_energy_conduits(hull: Color, accent_a: Color, accent_b: Color) -> void:
	var r := _arena_rect
	var cy := r.get_center().y
	var pipe_hull := Color(hull.r * 1.15, hull.g * 1.15, hull.b * 1.15, 0.72)
	var channel_ys := [r.position.y + 68.0, cy - 86.0, cy + 86.0, r.end.y - 68.0]

	# Parallel glowing cyan/electric-blue energy conduits & corner capacitor manifolds.
	for i in range(channel_ys.size()):
		var py: float = channel_ys[i]
		draw_rect(Rect2(r.position.x + 12.0, py - 6.0, r.size.x - 24.0, 12.0), pipe_hull)
		var core_col := accent_a if i % 2 == 0 else accent_b
		draw_rect(Rect2(r.position.x + 16.0, py - 2.0, r.size.x - 32.0, 4.0), Color(core_col.r, core_col.g, core_col.b, 0.28))

		# Animated traveling plasma packet along each conduit.
		var travel := fmod(_anim_time * (95.0 + float(i) * 18.0) + float(i) * 70.0, r.size.x - 44.0)
		var px := r.position.x + 18.0 + travel if i % 2 == 0 else r.end.x - 30.0 - travel
		draw_rect(Rect2(px, py - 3.0, 14.0, 6.0), Color(core_col.r, core_col.g, core_col.b, 0.52))

	# Vertical bus interconnects & junction nodes.
	for jx in [r.position.x + 76.0, r.end.x - 84.0]:
		draw_rect(Rect2(jx, r.position.y + 24.0, 8.0, r.size.y - 48.0), pipe_hull)
		for py in channel_ys:
			draw_rect(Rect2(jx - 4.0, py - 8.0, 16.0, 16.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.28))
			draw_rect(Rect2(jx - 4.0, py - 8.0, 16.0, 16.0), Color(accent_b.r, accent_b.g, accent_b.b, 0.45), false, 1.0)


func _draw_observation_deck(hull: Color, accent_a: Color, accent_b: Color) -> void:
	var r := _arena_rect
	var viewport_rect := Rect2(r.position.x + 18.0, r.position.y + 34.0, r.size.x - 36.0, r.size.y - 68.0)
	_draw_starfield_band(viewport_rect, accent_b, accent_a, 7)

	# Soft violet-magenta cosmic nebula cloud across the observation glass.
	draw_circle(Vector2(r.get_center().x - 56.0, r.get_center().y - 42.0), 86.0, Color(accent_a.r, accent_a.g, accent_a.b, 0.10))
	draw_circle(Vector2(r.get_center().x + 48.0, r.get_center().y + 64.0), 74.0, Color(accent_b.r, accent_b.g, accent_b.b, 0.09))

	# Alien ringed planet visible through upper-right observation pane.
	var planet_center := Vector2(r.end.x - 94.0, r.position.y + 132.0)
	draw_circle(planet_center, 34.0, Color(0.117647, 0.360784, 0.54902, 0.58))
	draw_circle(planet_center + Vector2(-8.0, -8.0), 22.0, Color(accent_b.r, accent_b.g, accent_b.b, 0.25))
	draw_line(planet_center + Vector2(-50.0, 14.0), planet_center + Vector2(50.0, -14.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.45), 3.0)
	draw_line(planet_center + Vector2(-46.0, 18.0), planet_center + Vector2(46.0, -10.0), Color(accent_b.r, accent_b.g, accent_b.b, 0.28), 2.0)

	# Armored panoramic window mullions framing the deck.
	for my in [r.position.y + 164.0, r.end.y - 164.0]:
		draw_rect(Rect2(viewport_rect.position.x, my - 4.0, viewport_rect.size.x, 8.0), Color(hull.r, hull.g, hull.b, 0.85))
	for mx in [r.position.x + 112.0, r.end.x - 118.0]:
		draw_rect(Rect2(mx, viewport_rect.position.y, 6.0, viewport_rect.size.y), Color(hull.r, hull.g, hull.b, 0.65))


func _draw_security_chamber(hull: Color, accent_a: Color, accent_b: Color) -> void:
	var r := _arena_rect
	var cy := r.get_center().y
	var armor_col := Color(hull.r * 1.15, hull.g * 1.15, hull.b * 1.15, 0.65)

	# Reinforced blast-door ribs & octagonal security bay border.
	draw_rect(Rect2(r.position.x + 16.0, r.position.y + 16.0, r.size.x - 32.0, r.size.y - 32.0), armor_col, false, 3.0)
	for y_rib in [r.position.y + 110.0, cy, r.end.y - 110.0]:
		draw_line(Vector2(r.position.x + 20.0, y_rib), Vector2(r.end.x - 20.0, y_rib), Color(accent_b.r, accent_b.g, accent_b.b, 0.16), 2.0)

	# Four corner defense turret / sensor housings with restrained red warning lights.
	var strobe_a := 0.55 if int(floor(_anim_time * 2.5)) % 2 == 0 else 0.18
	var strobe_b := 0.18 if int(floor(_anim_time * 2.5)) % 2 == 0 else 0.55
	var corners := [
		Vector2(r.position.x + 34.0, r.position.y + 34.0),
		Vector2(r.end.x - 54.0, r.position.y + 34.0),
		Vector2(r.position.x + 34.0, r.end.y - 54.0),
		Vector2(r.end.x - 54.0, r.end.y - 54.0),
	]
	for idx in range(corners.size()):
		var c: Vector2 = corners[idx]
		draw_rect(Rect2(c.x, c.y, 20.0, 20.0), armor_col)
		draw_rect(Rect2(c.x, c.y, 20.0, 20.0), Color(accent_b.r, accent_b.g, accent_b.b, 0.32), false, 1.0)
		var lamp_alpha := strobe_a if idx % 2 == 0 else strobe_b
		draw_rect(Rect2(c.x + 6.0, c.y + 6.0, 8.0, 8.0), Color(accent_a.r, accent_a.g, accent_a.b, lamp_alpha))

	# Subtle laser scanner beam line sweeping vertically in low-alpha cyan.
	var scan_y := r.position.y + 56.0 + (0.5 + 0.5 * sin(_anim_time * 1.4)) * (r.size.y - 112.0)
	draw_line(Vector2(r.position.x + 24.0, scan_y), Vector2(r.end.x - 24.0, scan_y), Color(accent_a.r, accent_a.g, accent_a.b, 0.14), 2.0)


func _draw_crew_quarters(hull: Color, accent_a: Color, accent_b: Color) -> void:
	var r := _arena_rect
	var glow := 0.24 + 0.10 * sin(_anim_time * 2.0)

	# Composite geometric floor tiling.
	for x_tile in range(int(r.position.x) + 28, int(r.end.x) - 24, 56):
		for y_tile in range(int(r.position.y) + 72, int(r.end.y) - 72, 64):
			draw_rect(Rect2(float(x_tile), float(y_tile), 46.0, 54.0), Color(hull.r, hull.g, hull.b, 0.26))
			draw_rect(Rect2(float(x_tile), float(y_tile), 46.0, 54.0), Color(accent_b.r, accent_b.g, accent_b.b, 0.14), false, 1.0)

	# Illuminated alien habitat doorways along upper & lower deck alcoves.
	for dx in [r.position.x + 38.0, r.position.x + 124.0, r.end.x - 164.0, r.end.x - 78.0]:
		# Top alcove doorway
		draw_rect(Rect2(dx, r.position.y + 12.0, 40.0, 42.0), Color(hull.r * 1.2, hull.g * 1.2, hull.b * 1.2, 0.65))
		draw_rect(Rect2(dx + 8.0, r.position.y + 16.0, 24.0, 34.0), Color(accent_a.r, accent_a.g, accent_a.b, glow))
		# Bottom alcove doorway
		draw_rect(Rect2(dx, r.end.y - 54.0, 40.0, 42.0), Color(hull.r * 1.2, hull.g * 1.2, hull.b * 1.2, 0.65))
		draw_rect(Rect2(dx + 8.0, r.end.y - 50.0, 24.0, 34.0), Color(accent_b.r, accent_b.g, accent_b.b, glow))


func _draw_research_lab(hull: Color, accent_a: Color, accent_b: Color) -> void:
	var r := _arena_rect
	var cy := r.get_center().y

	# Cool cryo-lab floor grid.
	for gx in range(int(r.position.x) + 24, int(r.end.x) - 12, 32):
		draw_line(Vector2(float(gx), r.position.y + 16.0), Vector2(float(gx), r.end.y - 16.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.10), 1.0)
	for gy in range(int(r.position.y) + 24, int(r.end.y) - 12, 32):
		draw_line(Vector2(r.position.x + 16.0, float(gy)), Vector2(r.end.x - 16.0, float(gy)), Color(accent_a.r, accent_a.g, accent_a.b, 0.10), 1.0)

	# Twin holographic specimen containment pods & schematic displays.
	var pod_rects := [
		Rect2(r.position.x + 48.0, r.position.y + 42.0, 88.0, 118.0),
		Rect2(r.end.x - 136.0, r.end.y - 160.0, 88.0, 118.0),
	]
	for p_idx in range(pod_rects.size()):
		var pod: Rect2 = pod_rects[p_idx]
		draw_rect(pod, Color(hull.r, hull.g, hull.b, 0.45))
		draw_rect(pod, Color(accent_a.r, accent_a.g, accent_a.b, 0.34), false, 2.0)
		for b in range(4):
			var rise := fmod(_anim_time * 24.0 + float(b) * 26.0 + float(p_idx) * 14.0, pod.size.y - 24.0)
			var bx := pod.position.x + 18.0 + float(b * 16)
			var by := pod.end.y - 12.0 - rise
			draw_rect(Rect2(bx, by, 6.0, 6.0), Color(accent_b.r, accent_b.g, accent_b.b, 0.35))

	# Projected holographic schematic frames opposite the pods.
	for holo in [
		Rect2(r.end.x - 140.0, r.position.y + 58.0, 96.0, 82.0),
		Rect2(r.position.x + 44.0, r.end.y - 140.0, 96.0, 82.0),
	]:
		draw_rect(holo, Color(accent_b.r, accent_b.g, accent_b.b, 0.10))
		draw_rect(holo, Color(accent_a.r, accent_a.g, accent_a.b, 0.28), false, 1.0)
		for bar in range(4):
			var bar_w := 28.0 + 36.0 * (0.5 + 0.5 * sin(_anim_time * 2.5 + float(bar)))
			draw_rect(Rect2(holo.position.x + 12.0, holo.position.y + 16.0 + float(bar * 15), bar_w, 6.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.24))

	draw_circle(Vector2(r.get_center().x, cy), 46.0, Color(accent_a.r, accent_a.g, accent_a.b, 0.14))


func _draw_reactor_core(hull: Color, accent_a: Color, accent_b: Color) -> void:
	var r := _arena_rect
	var center := r.get_center()
	var pulse := 0.5 + 0.5 * sin(_anim_time * 3.0)

	# Radial power conduits feeding corners.
	for corner in [
		Vector2(r.position.x + 24.0, r.position.y + 24.0),
		Vector2(r.end.x - 24.0, r.position.y + 24.0),
		Vector2(r.position.x + 24.0, r.end.y - 24.0),
		Vector2(r.end.x - 24.0, r.end.y - 24.0),
	]:
		draw_line(center, corner, Color(hull.r * 1.3, hull.g * 1.3, hull.b * 1.3, 0.72), 8.0)
		draw_line(center, corner, Color(accent_b.r, accent_b.g, accent_b.b, 0.25 + 0.15 * pulse), 2.0)

	# Top & bottom cooling radiator fins.
	for fx in range(int(r.position.x) + 32, int(r.end.x) - 32, 24):
		draw_rect(Rect2(float(fx), r.position.y + 8.0, 10.0, 26.0), Color(hull.r, hull.g, hull.b, 0.7))
		draw_rect(Rect2(float(fx), r.end.y - 34.0, 10.0, 26.0), Color(hull.r, hull.g, hull.b, 0.7))

	# Enormous concentric glowing reactor core under center court.
	draw_circle(center, 88.0, Color(hull.r, hull.g, hull.b, 0.55))
	draw_circle(center, 74.0 + pulse * 6.0, Color(accent_b.r, accent_b.g, accent_b.b, 0.20))
	draw_arc(center, 66.0, 0.0, TAU, 32, Color(accent_a.r, accent_a.g, accent_a.b, 0.36), 4.0)
	draw_arc(center, 44.0, 0.0, TAU, 24, Color(accent_b.r, accent_b.g, accent_b.b, 0.38), 3.0)
	draw_circle(center, 22.0 + pulse * 4.0, Color(accent_a.r, accent_a.g, accent_a.b, 0.34))


func _draw_command_bridge(hull: Color, accent_a: Color, accent_b: Color) -> void:
	var r := _arena_rect
	var center := r.get_center()

	# Forward starship bridge viewport at upper & lower wing panes.
	_draw_starfield_band(Rect2(r.position.x + 24.0, r.position.y + 20.0, r.size.x - 48.0, 74.0), accent_a, accent_b, 9)
	_draw_starfield_band(Rect2(r.position.x + 24.0, r.end.y - 94.0, r.size.x - 48.0, 74.0), accent_a, accent_b, 10)

	# Tactical bridge console arcs & animated telemetry screens.
	for console_y in [r.position.y + 114.0, r.end.y - 166.0]:
		draw_rect(Rect2(r.position.x + 32.0, console_y, r.size.x - 64.0, 52.0), Color(hull.r, hull.g, hull.b, 0.62))
		draw_rect(Rect2(r.position.x + 32.0, console_y, r.size.x - 64.0, 52.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.30), false, 2.0)
		for i in range(6):
			var bar_h := 10.0 + 22.0 * (0.5 + 0.5 * sin(_anim_time * 2.8 + float(i) * 1.1))
			var col := accent_a if i % 2 == 0 else accent_b
			draw_rect(Rect2(r.position.x + 48.0 + float(i * 40), console_y + 42.0 - bar_h, 24.0, bar_h), Color(col.r, col.g, col.b, 0.28))

	# Command holo-table ring at center.
	draw_arc(center, 62.0, 0.0, TAU, 28, Color(accent_a.r, accent_a.g, accent_a.b, 0.24), 2.0)
	draw_arc(center, 46.0, 0.0, TAU, 24, Color(accent_b.r, accent_b.g, accent_b.b, 0.22), 2.0)


func _draw_alien_throne(hull: Color, accent_a: Color, accent_b: Color) -> void:
	var r := _arena_rect
	var center := r.get_center()
	var pulse := 0.5 + 0.5 * sin(_anim_time * 2.6)

	# Sovereign throne sanctum outer frame & imperial energy spires along walls.
	draw_rect(Rect2(r.position.x + 12.0, r.position.y + 12.0, r.size.x - 24.0, r.size.y - 24.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.18), false, 2.0)
	for sx in range(int(r.position.x) + 34, int(r.end.x) - 34, 46):
		draw_rect(Rect2(float(sx), r.position.y + 6.0, 14.0, 28.0), Color(hull.r, hull.g, hull.b, 0.85))
		draw_rect(Rect2(float(sx) + 4.0, r.position.y + 10.0, 6.0, 20.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.34))
		draw_rect(Rect2(float(sx), r.end.y - 34.0, 14.0, 28.0), Color(hull.r, hull.g, hull.b, 0.85))
		draw_rect(Rect2(float(sx) + 4.0, r.end.y - 30.0, 6.0, 20.0), Color(accent_a.r, accent_a.g, accent_a.b, 0.34))

	# Tiered Xeno Throne dais steps on the right (guardian) half of the court.
	for step in range(3):
		var inset := float(step) * 26.0
		var dais := Rect2(center.x + 20.0 + inset, center.y - 130.0 + inset, (r.end.x - center.x - 36.0) - inset, 260.0 - inset * 2.0)
		if dais.size.x > 16.0 and dais.size.y > 16.0:
			draw_rect(dais, Color(hull.r, hull.g, hull.b, 0.24))
			draw_rect(dais, Color(accent_a.r, accent_a.g, accent_a.b, 0.24), false, 2.0)

	# Enormous central Ship Core monolith + dual concentric energy rings + orbiting nodes.
	draw_circle(center, 96.0, Color(hull.r, hull.g, hull.b, 0.45))
	draw_arc(center, 84.0 + pulse * 4.0, 0.0, TAU, 36, Color(accent_a.r, accent_a.g, accent_a.b, 0.34), 3.0)
	draw_arc(center, 58.0, 0.0, TAU, 28, Color(accent_b.r, accent_b.g, accent_b.b, 0.36), 3.0)
	draw_circle(center, 26.0 + pulse * 5.0, Color(accent_a.r, accent_a.g, accent_a.b, 0.26))

	for orb in range(4):
		var ang := _anim_time * 1.4 + float(orb) * (TAU * 0.25)
		var pos := center + Vector2(cos(ang), sin(ang)) * 72.0
		draw_rect(Rect2(pos.x - 4.0, pos.y - 4.0, 8.0, 8.0), Color(accent_b.r, accent_b.g, accent_b.b, 0.52))
