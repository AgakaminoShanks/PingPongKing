class_name PowerUpManager
extends Node2D
## Orchestrates power-up spawning, fair arena placement, collision collection,
## timed active effects, overlap/opposing replacement, shield goal deflection,
## and guaranteed restoration on expiration, restart, or match end.

signal power_up_spawned(data: PowerUpData, position: Vector2)
signal power_up_collected(data: PowerUpData, collector_side: int)
signal power_up_expired(data: PowerUpData, target_side: int)
signal active_effects_changed(effects_summary: Array)
signal shield_deflected(defending_side: int)

const DEFAULT_SPAWN_COOLDOWN: float = 7.5
const DEFAULT_INITIAL_DELAY: float = 3.5
const RETRY_DELAY_SECONDS: float = 2.5
const MAX_ALLOWED_PICKUPS: int = 2
const PICKUP_PADDLE_MARGIN_X: float = 76.0
const PICKUP_WALL_MARGIN_Y: float = 42.0
const MIN_PICKUP_SEPARATION: float = 48.0
const MIN_BALL_SPAWN_DISTANCE: float = 42.0

var _arena: Arena
var _player_paddle: PlayerPaddle
var _ai_paddle: AIPaddle
var _ball: Ball
var _boss_manager: Node = null

var _enabled: bool = false
var _paused: bool = false
var _reduced_effects: bool = false
var _spawn_probability: float = 0.0
var _spawn_cooldown: float = DEFAULT_SPAWN_COOLDOWN
var _initial_delay: float = DEFAULT_INITIAL_DELAY
var _max_simultaneous_pickups: int = 1
var _allowed_types: Array[String] = []
var _catalog: Dictionary = {}

var _spawn_timer: float = DEFAULT_INITIAL_DELAY
var _active_pickups: Array[PowerUpPickup] = []
var _active_effects: Array[PowerUpEffect] = []
var _shield_flash_timer: float = 0.0
var _shield_flash_side: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_catalog = PowerUpCatalog.build_all()


func configure(
	arena: Arena,
	player_paddle: PlayerPaddle,
	ai_paddle: AIPaddle,
	ball: Ball,
	config: Dictionary = {},
	reduced_effects: bool = false
) -> void:
	_arena = arena
	_player_paddle = player_paddle
	_ai_paddle = ai_paddle
	_ball = ball
	_reduced_effects = reduced_effects
	if _catalog.is_empty():
		_catalog = PowerUpCatalog.build_all()

	clear_all()

	_enabled = bool(config.get("enabled", false))
	_spawn_probability = clampf(float(config.get("spawn_probability", 0.45)), 0.0, 1.0)
	_spawn_cooldown = maxf(float(config.get("spawn_cooldown", DEFAULT_SPAWN_COOLDOWN)), 1.0)
	_initial_delay = maxf(float(config.get("initial_delay", DEFAULT_INITIAL_DELAY)), 0.5)
	_max_simultaneous_pickups = clampi(int(config.get("max_simultaneous_pickups", 1)), 1, MAX_ALLOWED_PICKUPS)

	_allowed_types.clear()
	var allowed_variant: Variant = config.get("allowed_types", [])
	if allowed_variant is Array:
		for item in (allowed_variant as Array):
			var id_str := str(item)
			if _catalog.has(id_str) and not _allowed_types.has(id_str):
				_allowed_types.append(id_str)

	_spawn_timer = _initial_delay
	visible = _enabled
	queue_redraw()


func is_enabled() -> bool:
	return _enabled


func set_paused(paused: bool) -> void:
	_paused = paused


func set_boss_manager(boss_manager: Node) -> void:
	_boss_manager = boss_manager


func get_boss_interaction_rules() -> Dictionary:
	if _boss_manager != null and is_instance_valid(_boss_manager) and _boss_manager.has_method("query_powerup_interaction_rules"):
		var rules: Variant = _boss_manager.call("query_powerup_interaction_rules")
		if rules is Dictionary:
			return rules as Dictionary
	return {"denied_ids": [], "corrupted_map": {}, "weakness_ids": []}


func set_reduced_effects(enabled: bool) -> void:
	_reduced_effects = enabled
	for pickup in _active_pickups:
		if is_instance_valid(pickup):
			pickup.set_reduced_effects(enabled)
	queue_redraw()


func get_active_pickups() -> Array[PowerUpPickup]:
	return _active_pickups.duplicate()


func get_active_effects() -> Array[PowerUpEffect]:
	return _active_effects.duplicate()


func get_active_effects_summary() -> Array[Dictionary]:
	var summary: Array[Dictionary] = []
	for eff in _active_effects:
		summary.append(eff.to_hud_dict())
	return summary


func has_active_shield(side: int) -> bool:
	for eff in _active_effects:
		if eff.get_power_up_type() == PowerUpData.PowerUpType.ENERGY_SHIELD and eff.target_side == side and eff.charges_remaining > 0:
			return true
	return false


func clear_all() -> void:
	_paused = false
	for pickup in _active_pickups:
		if is_instance_valid(pickup):
			if pickup.collected.is_connected(_on_pickup_collected):
				pickup.collected.disconnect(_on_pickup_collected)
			if pickup.get_parent() == self:
				remove_child(pickup)
			pickup.queue_free()
	_active_pickups.clear()

	var had_effects := not _active_effects.is_empty()
	_active_effects.clear()
	_shield_flash_timer = 0.0
	_shield_flash_side = 0
	_spawn_timer = _initial_delay
	_restore_all_modifiers()
	if had_effects:
		active_effects_changed.emit([])
	queue_redraw()


func step_powerups(delta: float, is_active_play: bool) -> void:
	if delta <= 0.0:
		return

	if _shield_flash_timer > 0.0:
		_shield_flash_timer = maxf(_shield_flash_timer - delta, 0.0)
		queue_redraw()

	# Step pickup animations & cleanup collected pickups even outside active rally.
	var finished_pickups: Array[PowerUpPickup] = []
	for pickup in _active_pickups:
		if not is_instance_valid(pickup):
			finished_pickups.append(pickup)
			continue
		if pickup.step_visual(delta):
			finished_pickups.append(pickup)
	for done in finished_pickups:
		_remove_pickup_node(done)

	if not _enabled or _paused or not is_active_play or _arena == null:
		return

	# Check deterministic ball overlap collection for active pickups.
	if _ball != null and _ball.is_active():
		for pickup in _active_pickups.duplicate():
			if is_instance_valid(pickup) and not pickup.is_collecting():
				if pickup.check_ball_overlap(_ball.global_position, _ball.ball_radius):
					var collector := -1 if _ball.get_direction().x >= 0.0 else 1
					pickup.trigger_collect(collector)
					break

		# Check Energy Shield goal defense strictly before LeftGoal/RightGoal trigger.
		_check_energy_shield_deflection()

	# Step active effect durations cleanly.
	var expired_effects: Array[PowerUpEffect] = []
	for eff in _active_effects:
		if eff.step(delta):
			expired_effects.append(eff)

	if not expired_effects.is_empty():
		for eff in expired_effects:
			_active_effects.erase(eff)
			power_up_expired.emit(eff.data, eff.target_side)
		_recompute_and_apply_modifiers()
		active_effects_changed.emit(get_active_effects_summary())
	elif not _active_effects.is_empty():
		active_effects_changed.emit(get_active_effects_summary())

	# Step spawn timer & probability roll.
	var live_count := _count_uncollected_pickups()
	if live_count < _max_simultaneous_pickups:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			if _rng.randf() <= _spawn_probability:
				var spawned := spawn_random_pickup()
				_spawn_timer = _spawn_cooldown if spawned != null else RETRY_DELAY_SECONDS
			else:
				_spawn_timer = RETRY_DELAY_SECONDS


func spawn_random_pickup(forced_id: String = "", forced_pos: Vector2 = Vector2(-1.0, -1.0)) -> PowerUpPickup:
	if _arena == null:
		return null
	if _catalog.is_empty():
		_catalog = PowerUpCatalog.build_all()
	if _count_uncollected_pickups() >= _max_simultaneous_pickups and forced_id.is_empty():
		return null

	var data: PowerUpData = null
	if not forced_id.is_empty():
		data = _catalog.get(forced_id, null) as PowerUpData
	else:
		data = _pick_weighted_power_up()
	if data == null:
		return null

	var spawn_pos := forced_pos
	if spawn_pos.x < 0.0 or spawn_pos.y < 0.0:
		spawn_pos = _find_fair_spawn_position()
	if not _is_position_in_safe_bounds(spawn_pos):
		return null

	var pickup := PowerUpPickup.new()
	add_child(pickup)
	pickup.configure(data, spawn_pos, _reduced_effects)
	pickup.collected.connect(_on_pickup_collected)
	_active_pickups.append(pickup)
	power_up_spawned.emit(data, spawn_pos)
	return pickup


func activate_power_up(power_up_id: String, collector_side: int) -> PowerUpEffect:
	if _catalog.is_empty():
		_catalog = PowerUpCatalog.build_all()
	var data := _catalog.get(power_up_id, null) as PowerUpData
	if data == null:
		return null

	var target_side := data.resolves_target_side(collector_side)

	# 1. Cancel any opposing effect on the same target scope.
	if not data.opposing_ids.is_empty():
		var to_remove: Array[PowerUpEffect] = []
		for existing in _active_effects:
			if existing.target_side == target_side and data.opposing_ids.has(existing.get_power_up_id()):
				to_remove.append(existing)
		for rem in to_remove:
			_active_effects.erase(rem)
			power_up_expired.emit(rem.data, rem.target_side)

	# 2. Enforce stacking policy: refresh existing same effect instead of compounding multipliers.
	var active_eff: PowerUpEffect = null
	for existing in _active_effects:
		if existing.get_power_up_id() == data.power_up_id and existing.target_side == target_side:
			existing.collector_side = collector_side
			existing.refresh()
			active_eff = existing
			break

	if active_eff == null:
		active_eff = PowerUpEffect.new(data, target_side, collector_side)
		_active_effects.append(active_eff)

	_recompute_and_apply_modifiers()
	active_effects_changed.emit(get_active_effects_summary())
	queue_redraw()
	return active_eff


func _on_pickup_collected(pickup: PowerUpPickup, collector_side: int) -> void:
	if pickup == null:
		return
	var data := pickup.get_data()
	if data == null:
		return
	activate_power_up(data.power_up_id, collector_side)
	if _boss_manager != null and is_instance_valid(_boss_manager) and collector_side < 0 and _boss_manager.has_method("evaluate_powerup_weakness"):
		_boss_manager.call("evaluate_powerup_weakness", data)
	power_up_collected.emit(data, collector_side)


func _check_energy_shield_deflection() -> void:
	if _ball == null or _arena == null or not _ball.is_active():
		return

	var ball_pos := _ball.global_position
	var ball_dir := _ball.get_direction()

	if ball_dir.x < 0.0 and has_active_shield(-1):
		var left_shield_x := _arena.get_left_x() + 5.0
		if ball_pos.x <= left_shield_x:
			_consume_shield_and_deflect(-1, 1, left_shield_x)
			return

	if ball_dir.x > 0.0 and has_active_shield(1):
		var right_shield_x := _arena.get_right_x() - 5.0
		if ball_pos.x >= right_shield_x:
			_consume_shield_and_deflect(1, -1, right_shield_x)


func try_shield_deflect_at_goal(defending_side: int) -> bool:
	if not _enabled or _ball == null or _arena == null or not has_active_shield(defending_side):
		return false
	if defending_side < 0:
		_consume_shield_and_deflect(-1, 1, _arena.get_left_x() + 5.0)
		return true
	elif defending_side > 0:
		_consume_shield_and_deflect(1, -1, _arena.get_right_x() - 5.0)
		return true
	return false


func _consume_shield_and_deflect(defending_side: int, out_dir_x: int, shield_x: float) -> void:
	_ball.deflect_from_shield(out_dir_x, shield_x)
	var shield_eff: PowerUpEffect = null
	for eff in _active_effects:
		if eff.get_power_up_type() == PowerUpData.PowerUpType.ENERGY_SHIELD and eff.target_side == defending_side:
			shield_eff = eff
			break
	if shield_eff != null and shield_eff.consume_charge():
		_active_effects.erase(shield_eff)
		power_up_expired.emit(shield_eff.data, shield_eff.target_side)
		active_effects_changed.emit(get_active_effects_summary())

	_shield_flash_side = defending_side
	_shield_flash_timer = 0.25 if not _reduced_effects else 0.1
	shield_deflected.emit(defending_side)
	queue_redraw()


func _recompute_and_apply_modifiers() -> void:
	var player_size_mult := 1.0
	var player_speed_mult := 1.0
	var ai_size_mult := 1.0
	var ai_speed_mult := 1.0
	var ball_speed_mult := 1.0
	var energy_ball_enabled := false
	var energy_hit_bonus := 0.0
	var energy_color := Color(0.85098, 0.27451, 0.937255, 1)

	for eff in _active_effects:
		if eff.data == null:
			continue
		match eff.get_power_up_type():
			PowerUpData.PowerUpType.PADDLE_EXPANSION, PowerUpData.PowerUpType.PADDLE_REDUCTION:
				if eff.target_side < 0:
					player_size_mult = eff.data.multiplier
				elif eff.target_side > 0:
					ai_size_mult = eff.data.multiplier
			PowerUpData.PowerUpType.PADDLE_BOOST:
				if eff.target_side < 0:
					player_speed_mult = eff.data.multiplier
				elif eff.target_side > 0:
					ai_speed_mult = eff.data.multiplier
			PowerUpData.PowerUpType.SPEED_BOOST, PowerUpData.PowerUpType.SLOW_BALL:
				ball_speed_mult *= eff.data.multiplier
			PowerUpData.PowerUpType.ENERGY_BALL:
				energy_ball_enabled = true
				ball_speed_mult *= eff.data.multiplier
				energy_hit_bonus = maxf(energy_hit_bonus, float(eff.data.special_modifier.get("hit_speed_bonus", 14.0)))
				energy_color = eff.data.primary_color

	ball_speed_mult = clampf(ball_speed_mult, 0.65, 1.45)

	if _player_paddle != null:
		_player_paddle.set_size_multiplier(player_size_mult)
		_player_paddle.set_speed_multiplier(player_speed_mult)
	if _ai_paddle != null:
		_ai_paddle.set_size_multiplier(ai_size_mult)
		_ai_paddle.set_speed_multiplier(ai_speed_mult)
	if _ball != null:
		_ball.set_speed_multiplier(ball_speed_mult)
		_ball.set_energy_ball_state(energy_ball_enabled, energy_hit_bonus, energy_color)


func _restore_all_modifiers() -> void:
	if _player_paddle != null:
		_player_paddle.reset_power_up_modifiers()
	if _ai_paddle != null:
		_ai_paddle.reset_power_up_modifiers()
	if _ball != null:
		_ball.reset_power_up_modifiers()


func _pick_weighted_power_up() -> PowerUpData:
	var pool := PowerUpCatalog.get_filtered(_allowed_types)
	if pool.is_empty():
		return null
	var total_weight := 0.0
	for item in pool:
		total_weight += item.spawn_weight
	if total_weight <= 0.0:
		return pool[_rng.randi() % pool.size()]
	var roll := _rng.randf() * total_weight
	var acc := 0.0
	for item in pool:
		acc += item.spawn_weight
		if roll <= acc:
			return item
	return pool[pool.size() - 1]


func _find_fair_spawn_position() -> Vector2:
	var center := _arena.get_center()
	var min_x := _arena.get_left_x() + PICKUP_PADDLE_MARGIN_X
	var max_x := _arena.get_right_x() - PICKUP_PADDLE_MARGIN_X
	if min_x > max_x:
		min_x = center.x
		max_x = center.x
	# Keep horizontal band centered symmetrically (+/- 46px around center) for equal access.
	var half_band := minf(46.0, (max_x - min_x) * 0.5)
	var fair_min_x := center.x - half_band
	var fair_max_x := center.x + half_band
	var min_y := _arena.get_top_y() + PICKUP_WALL_MARGIN_Y
	var max_y := _arena.get_bottom_y() - PICKUP_WALL_MARGIN_Y

	for _attempt in range(12):
		var cand := Vector2(
			_rng.randf_range(fair_min_x, fair_max_x),
			_rng.randf_range(min_y, max_y)
		)
		if _is_spawn_clear(cand):
			return cand

	return center


func _is_spawn_clear(pos: Vector2) -> bool:
	if _ball != null and pos.distance_to(_ball.global_position) < MIN_BALL_SPAWN_DISTANCE:
		return false
	for pickup in _active_pickups:
		if is_instance_valid(pickup) and not pickup.is_collecting():
			if pos.distance_to(pickup.global_position) < MIN_PICKUP_SEPARATION:
				return false
	return true


func _is_position_in_safe_bounds(pos: Vector2) -> bool:
	if _arena == null:
		return false
	return (
		pos.x >= _arena.get_left_x() + PICKUP_PADDLE_MARGIN_X
		and pos.x <= _arena.get_right_x() - PICKUP_PADDLE_MARGIN_X
		and pos.y >= _arena.get_top_y() + PowerUpPickup.PICKUP_RADIUS + 4.0
		and pos.y <= _arena.get_bottom_y() - PowerUpPickup.PICKUP_RADIUS - 4.0
	)


func _count_uncollected_pickups() -> int:
	var count := 0
	for pickup in _active_pickups:
		if is_instance_valid(pickup) and not pickup.is_collecting():
			count += 1
	return count


func _remove_pickup_node(pickup: PowerUpPickup) -> void:
	_active_pickups.erase(pickup)
	if is_instance_valid(pickup):
		if pickup.collected.is_connected(_on_pickup_collected):
			pickup.collected.disconnect(_on_pickup_collected)
		if pickup.get_parent() == self:
			remove_child(pickup)
		pickup.queue_free()


func _draw() -> void:
	if not _enabled or _arena == null:
		return

	var top_y := _arena.get_top_y() + 4.0
	var bot_y := _arena.get_bottom_y() - 4.0

	if has_active_shield(-1):
		var sx := _arena.get_left_x() + 3.0
		var col := Color(0.203922, 0.827451, 0.6, 0.85)
		draw_line(Vector2(sx, top_y), Vector2(sx, bot_y), col, 3.0)
		if not _reduced_effects:
			draw_line(Vector2(sx + 3.0, top_y), Vector2(sx + 3.0, bot_y), Color(col.r, col.g, col.b, 0.25), 4.0)

	if has_active_shield(1):
		var sx := _arena.get_right_x() - 3.0
		var col := Color(0.203922, 0.827451, 0.6, 0.85)
		draw_line(Vector2(sx, top_y), Vector2(sx, bot_y), col, 3.0)
		if not _reduced_effects:
			draw_line(Vector2(sx - 3.0, top_y), Vector2(sx - 3.0, bot_y), Color(col.r, col.g, col.b, 0.25), 4.0)

	if _shield_flash_timer > 0.0 and _shield_flash_side != 0:
		var fx := _arena.get_left_x() + 4.0 if _shield_flash_side < 0 else _arena.get_right_x() - 4.0
		var alpha := clampf(_shield_flash_timer / 0.25, 0.0, 1.0)
		draw_line(Vector2(fx, top_y), Vector2(fx, bot_y), Color(0.8, 1.0, 0.94, alpha), 5.0)
