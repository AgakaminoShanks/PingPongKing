class_name WorldThemeEffects
extends RefCounted
## Lightweight pooled 2D particle system for environmental atmosphere.
## Pre-allocates a fixed pool on configuration so stepping and drawing produce
## zero per-frame object allocations and scale smoothly across quality tiers.

const MAX_POOL_SIZE: int = 40

var _enabled: bool = false
var _profile: Dictionary = {}
var _arena_rect: Rect2 = Rect2(12.0, 100.0, 336.0, 516.0)
var _active_count: int = 0
var _quality_tier: int = WorldThemeData.QualityTier.HIGH
var _rng_state: int = 1337

# Fixed-capacity parallel PackedArrays avoid per-frame allocations.
var _pos_x: PackedFloat32Array = PackedFloat32Array()
var _pos_y: PackedFloat32Array = PackedFloat32Array()
var _vel_x: PackedFloat32Array = PackedFloat32Array()
var _vel_y: PackedFloat32Array = PackedFloat32Array()
var _age: PackedFloat32Array = PackedFloat32Array()
var _lifetime: PackedFloat32Array = PackedFloat32Array()
var _size: PackedFloat32Array = PackedFloat32Array()
var _alpha: PackedFloat32Array = PackedFloat32Array()
var _phase: PackedFloat32Array = PackedFloat32Array()
var _color_flag: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	_pos_x.resize(MAX_POOL_SIZE)
	_pos_y.resize(MAX_POOL_SIZE)
	_vel_x.resize(MAX_POOL_SIZE)
	_vel_y.resize(MAX_POOL_SIZE)
	_age.resize(MAX_POOL_SIZE)
	_lifetime.resize(MAX_POOL_SIZE)
	_size.resize(MAX_POOL_SIZE)
	_alpha.resize(MAX_POOL_SIZE)
	_phase.resize(MAX_POOL_SIZE)
	_color_flag.resize(MAX_POOL_SIZE)


func configure(profile: Dictionary, arena_rect: Rect2, seed_key: String, quality_tier: int) -> void:
	_profile = profile.duplicate(true)
	_arena_rect = arena_rect
	_quality_tier = quality_tier
	_enabled = bool(_profile.get("enabled", false))
	if not _enabled:
		_active_count = 0
		return

	var base_count := clampi(int(_profile.get("count", 0)), 0, MAX_POOL_SIZE)
	_active_count = _compute_scaled_count(base_count, quality_tier)
	_rng_state = maxi(abs(seed_key.hash()), 17)
	for i in range(_active_count):
		_respawn_particle(i, true)


func set_quality_tier(quality_tier: int) -> void:
	if _quality_tier == quality_tier:
		return
	_quality_tier = quality_tier
	if not _enabled:
		_active_count = 0
		return
	var prev_count := _active_count
	var base_count := clampi(int(_profile.get("count", 0)), 0, MAX_POOL_SIZE)
	_active_count = _compute_scaled_count(base_count, quality_tier)
	for i in range(prev_count, _active_count):
		_respawn_particle(i, true)


func get_active_count() -> int:
	return _active_count if _enabled else 0


func is_enabled() -> bool:
	return _enabled and _active_count > 0


func step(delta: float) -> void:
	if not _enabled or _active_count <= 0 or delta <= 0.0:
		return

	var behavior := str(_profile.get("behavior", "drift"))
	var center := _arena_rect.get_center()
	var left_bound := _arena_rect.position.x + 6.0
	var right_bound := _arena_rect.end.x - 6.0
	var top_bound := _arena_rect.position.y + 6.0
	var bottom_bound := _arena_rect.end.y - 6.0

	for i in range(_active_count):
		var a := _age[i] + delta
		var life := _lifetime[i]
		if a >= life:
			_respawn_particle(i, false)
			continue
		_age[i] = a

		var px := _pos_x[i]
		var py := _pos_y[i]
		if behavior == "orbit":
			var ph := _phase[i] + delta * (_vel_x[i] * 0.02)
			_phase[i] = ph
			var radius := _vel_y[i]
			px = center.x + cos(ph) * radius
			py = center.y + sin(ph) * radius
		else:
			px += _vel_x[i] * delta
			py += _vel_y[i] * delta
			if behavior == "pulse":
				px += sin(a * 2.4 + _phase[i]) * 4.0 * delta
			if px < left_bound or px > right_bound or py < top_bound or py > bottom_bound:
				_respawn_particle(i, false)
				continue

		_pos_x[i] = px
		_pos_y[i] = py


func draw_particles(canvas: CanvasItem, anim_time: float, quality_tier: int) -> void:
	if not _enabled or _active_count <= 0 or canvas == null:
		return

	var style := str(_profile.get("style", "dust"))
	var col_a: Color = _profile.get("color_primary", Color(0.133333, 0.827451, 0.933333, 1))
	var col_b: Color = _profile.get("color_secondary", Color(0.658824, 0.333333, 0.968627, 1))
	var quality_alpha_scale := 0.72 if quality_tier == WorldThemeData.QualityTier.REDUCED else 1.0

	for i in range(_active_count):
		var life := maxf(_lifetime[i], 0.01)
		var norm_age := clampf(_age[i] / life, 0.0, 1.0)
		var fade := sin(norm_age * PI)
		if quality_tier == WorldThemeData.QualityTier.REDUCED:
			fade = maxf(fade, 0.65)
		var alpha := _alpha[i] * fade * quality_alpha_scale
		if alpha <= 0.01:
			continue

		var base_col := col_a
		if _color_flag[i] == 1:
			base_col = col_b
		elif _color_flag[i] == 2:
			base_col = Color(0.92, 0.97, 1.0, 1.0)

		var draw_col := Color(base_col.r, base_col.g, base_col.b, alpha)
		var px := _pos_x[i]
		var py := _pos_y[i]
		var sz := _size[i]

		match style:
			"energy":
				var pulse_sz := sz + 0.6 * sin(anim_time * 3.0 + _phase[i])
				canvas.draw_rect(Rect2(px - pulse_sz * 0.5, py - pulse_sz * 0.5, pulse_sz, pulse_sz), draw_col)
				if quality_tier == WorldThemeData.QualityTier.HIGH:
					canvas.draw_rect(Rect2(px - pulse_sz, py - pulse_sz, pulse_sz * 2.0, pulse_sz * 2.0), Color(base_col.r, base_col.g, base_col.b, alpha * 0.28))
			"sparks":
				canvas.draw_rect(Rect2(px - sz * 0.5, py - sz * 0.5, sz * 1.4, maxf(sz * 0.7, 1.0)), draw_col)
			"bubbles":
				canvas.draw_rect(Rect2(px - sz * 0.5, py - sz * 0.5, sz, sz), Color(base_col.r, base_col.g, base_col.b, alpha * 0.45))
				canvas.draw_rect(Rect2(px - sz * 0.5, py - sz * 0.5, sz, sz), draw_col, false, 1.0)
			"stars":
				var twinkle := 0.55 + 0.45 * sin(anim_time * 2.2 + _phase[i])
				canvas.draw_rect(Rect2(px, py, sz, sz), Color(base_col.r, base_col.g, base_col.b, alpha * twinkle))
			_:
				canvas.draw_rect(Rect2(px - sz * 0.5, py - sz * 0.5, sz, sz), draw_col)


func _compute_scaled_count(base_count: int, quality_tier: int) -> int:
	if base_count <= 0:
		return 0
	match quality_tier:
		WorldThemeData.QualityTier.REDUCED:
			return maxi(int(round(float(base_count) * 0.35)), 3)
		WorldThemeData.QualityTier.STANDARD:
			return maxi(int(round(float(base_count) * 0.7)), 4)
		_:
			return mini(base_count, MAX_POOL_SIZE)


func _respawn_particle(idx: int, stagger_age: bool) -> void:
	var r := _arena_rect
	var behavior := str(_profile.get("behavior", "drift"))
	var spawn_area := str(_profile.get("spawn_area", "full"))

	var min_life := float(_profile.get("lifetime_min", 1.8))
	var max_life := float(_profile.get("lifetime_max", 4.0))
	var life := lerpf(min_life, max_life, _next_rand())
	_lifetime[idx] = life
	_age[idx] = life * _next_rand() if stagger_age else 0.0

	_size[idx] = lerpf(float(_profile.get("size_min", 1.5)), float(_profile.get("size_max", 3.0)), _next_rand())
	_alpha[idx] = lerpf(float(_profile.get("opacity_min", 0.14)), float(_profile.get("opacity_max", 0.42)), _next_rand())
	_phase[idx] = _next_rand() * TAU

	var roll := _next_rand()
	_color_flag[idx] = 0 if roll < 0.55 else (1 if roll < 0.88 else 2)

	var spd := lerpf(float(_profile.get("speed_min", 10.0)), float(_profile.get("speed_max", 28.0)), _next_rand())
	if behavior == "orbit":
		var radius := lerpf(34.0, minf(r.size.x, r.size.y) * 0.32, _next_rand())
		var ang := _phase[idx]
		var center := r.get_center()
		_pos_x[idx] = center.x + cos(ang) * radius
		_pos_y[idx] = center.y + sin(ang) * radius
		_vel_x[idx] = spd if _next_rand() >= 0.3 else -spd
		_vel_y[idx] = radius
		return

	var base_dir: Vector2 = _profile.get("direction", Vector2(0.0, 1.0))
	if base_dir.length_squared() < 0.001:
		base_dir = Vector2(0.0, 1.0)
	base_dir = base_dir.normalized()
	var spread_rad := deg_to_rad(float(_profile.get("spread_deg", 25.0)))
	var angle := base_dir.angle() + (_next_rand() * 2.0 - 1.0) * spread_rad
	_vel_x[idx] = cos(angle) * spd
	_vel_y[idx] = sin(angle) * spd

	match spawn_area:
		"center":
			var c := r.get_center()
			_pos_x[idx] = c.x + (_next_rand() * 2.0 - 1.0) * 76.0
			_pos_y[idx] = c.y + (_next_rand() * 2.0 - 1.0) * 96.0
		"edges":
			if _next_rand() < 0.5:
				_pos_x[idx] = r.position.x + lerpf(16.0, r.size.x - 16.0, _next_rand())
				_pos_y[idx] = r.position.y + 20.0 if _next_rand() < 0.5 else r.end.y - 20.0
			else:
				_pos_x[idx] = r.position.x + 22.0 if _next_rand() < 0.5 else r.end.x - 22.0
				_pos_y[idx] = r.position.y + lerpf(24.0, r.size.y - 24.0, _next_rand())
		"conduits":
			var cy := r.get_center().y
			var lanes := [r.position.y + 68.0, cy - 86.0, cy + 86.0, r.end.y - 68.0]
			var lane_y: float = lanes[int(_next_rand() * float(lanes.size())) % lanes.size()]
			_pos_x[idx] = r.position.x + lerpf(20.0, r.size.x - 20.0, _next_rand())
			_pos_y[idx] = lane_y + (_next_rand() * 2.0 - 1.0) * 10.0
		"upper":
			_pos_x[idx] = r.position.x + lerpf(18.0, r.size.x - 18.0, _next_rand())
			_pos_y[idx] = r.position.y + lerpf(18.0, r.size.y * 0.48, _next_rand())
		_:
			_pos_x[idx] = r.position.x + lerpf(18.0, r.size.x - 18.0, _next_rand())
			_pos_y[idx] = r.position.y + lerpf(18.0, r.size.y - 18.0, _next_rand())


func _next_rand() -> float:
	_rng_state = int((_rng_state * 1103515245 + 12345) & 0x7FFFFFFF)
	return float(_rng_state % 10000) / 10000.0
