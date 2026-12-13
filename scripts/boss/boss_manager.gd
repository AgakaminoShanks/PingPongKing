class_name BossManager
extends Node2D
## Centralized encounter coordinator for PingPongKing campaign bosses.
## Owns boss lifecycle, phase tracking, common five-stage ability execution
## (IDLE -> TELEGRAPH -> CAST -> ACTIVE -> COOLDOWN -> IDLE), Zone/Terrain management,
## counter resolution, and guaranteed cleanup on pause, restart, or match completion.

signal boss_encounter_started(boss_data: BossData)
signal boss_phase_changed(phase_number: int, phase_name: String)
signal ability_state_changed(ability_id: String, new_state: int, status_info: Dictionary)
signal ability_telegraphed(ability_data: BossAbilityData, target_pos: Vector2)
signal ability_cast(ability_data: BossAbilityData)
signal ability_activated(ability_data: BossAbilityData, zone_rect: Rect2)
signal ability_countered(ability_data: BossAbilityData)
signal ability_ended(ability_data: BossAbilityData, reason: String)
signal boss_defeated(boss_data: BossData)

const MIN_ZONE_PADDLE_MARGIN_X: float = 44.0
const MIN_ZONE_WALL_MARGIN_Y: float = 12.0

var _boss_data: BossData
var _arena: Arena
var _player_paddle: PlayerPaddle
var _ai_paddle: AIPaddle
var _ball: Ball
var _power_up_manager: PowerUpManager

var _encounter_active: bool = false
var _paused: bool = false
var _terminated: bool = false
var _reduced_effects: bool = false

var _current_phase_number: int = 1
var _current_phase_cfg: Dictionary = {}
var _idle_wait_timer: float = 2.5
var _lane_cursor: int = 0
var _ball_was_in_zone: bool = false

var _runtimes: Array[BossAbilityRuntime] = []
var _active_zones: Dictionary = {} # ability_id -> BossZoneEffect


func configure(
	boss_data: BossData,
	arena: Arena,
	player_paddle: PlayerPaddle,
	ai_paddle: AIPaddle,
	ball: Ball,
	power_up_manager: PowerUpManager = null,
	reduced_effects: bool = false
) -> void:
	_encounter_active = false
	clear_all()

	_boss_data = boss_data
	_arena = arena
	_player_paddle = player_paddle
	_ai_paddle = ai_paddle
	_ball = ball
	_power_up_manager = power_up_manager
	_reduced_effects = reduced_effects
	_terminated = false
	_paused = false
	_lane_cursor = 0
	_ball_was_in_zone = false

	_runtimes.clear()
	if _boss_data == null:
		_encounter_active = false
		visible = false
		if _ai_paddle != null:
			_ai_paddle.set_boss_visual_profile({})
		return

	_encounter_active = true
	visible = true
	_idle_wait_timer = maxf(_boss_data.initial_ability_delay, 0.5)
	_current_phase_cfg = _boss_data.resolve_phase_for_scores(0, 0)
	_current_phase_number = int(_current_phase_cfg.get("phase_number", 1))

	for ab in _boss_data.abilities:
		if ab != null:
			_runtimes.append(BossAbilityRuntime.new(ab))

	if _ai_paddle != null:
		_ai_paddle.set_boss_visual_profile(_boss_data.visual_profile)
		_ai_paddle.set_boss_visual_state("idle", 0.0)

	boss_encounter_started.emit(_boss_data)
	_emit_primary_status()


func is_enabled() -> bool:
	return _boss_data != null and _encounter_active and not _terminated


func is_terminated() -> bool:
	return _terminated


func get_boss_data() -> BossData:
	return _boss_data


func get_current_phase_number() -> int:
	return _current_phase_number


func get_current_phase_name() -> String:
	return str(_current_phase_cfg.get("phase_name", "PHASE 1"))


func get_ability_runtime(ability_id: String) -> BossAbilityRuntime:
	for rt in _runtimes:
		if rt.data != null and rt.data.ability_id == ability_id:
			return rt
	return null


func get_primary_status() -> Dictionary:
	if not is_enabled():
		return {}
	if _runtimes.is_empty():
		return {
			"boss_name": _boss_data.display_name,
			"phase_number": _current_phase_number,
			"phase_name": get_current_phase_name(),
			"state": BossAbilityRuntime.AbilityState.IDLE,
			"state_name": "IDLE",
		}
	# Prefer any busy ability, otherwise cooldown, otherwise first idle ability.
	var selected: BossAbilityRuntime = _runtimes[0]
	for rt in _runtimes:
		if rt.is_busy():
			selected = rt
			break
		if rt.is_on_cooldown() and selected.is_idle():
			selected = rt
	var status := selected.to_status_dict()
	status["boss_name"] = _boss_data.display_name
	status["phase_number"] = _current_phase_number
	status["phase_name"] = get_current_phase_name()
	status["idle_wait_seconds"] = maxf(_idle_wait_timer, 0.0)
	return status


func get_active_zones() -> Array[BossZoneEffect]:
	var zones: Array[BossZoneEffect] = []
	for z in _active_zones.values():
		var zone := z as BossZoneEffect
		if zone != null and is_instance_valid(zone):
			zones.append(zone)
	return zones


func set_paused(paused: bool) -> void:
	_paused = paused


func set_reduced_effects(enabled: bool) -> void:
	_reduced_effects = enabled
	for z in _active_zones.values():
		var zone := z as BossZoneEffect
		if zone != null and is_instance_valid(zone):
			zone.set_reduced_effects(enabled)


func on_scores_updated(player_score: int, ai_score: int) -> void:
	if not is_enabled():
		return
	var next_phase := _boss_data.resolve_phase_for_scores(player_score, ai_score)
	var next_num := int(next_phase.get("phase_number", 1))
	_current_phase_cfg = next_phase
	if next_num != _current_phase_number:
		_current_phase_number = next_num
		boss_phase_changed.emit(_current_phase_number, get_current_phase_name())
		_emit_primary_status()


func on_paddle_bounced(paddle_side: int) -> void:
	if not is_enabled() or _paused or _terminated:
		return
	if paddle_side >= 0:
		return

	var fast_bonus := false
	if _ball != null and _ball.is_energy_ball_enabled():
		fast_bonus = true

	for rt in _runtimes:
		if rt.state != BossAbilityRuntime.AbilityState.ACTIVE or rt.data == null:
			continue
		if rt.data.counter_type != "paddle_returns":
			continue
		var threshold := float(rt.data.counter_params.get("fast_return_speed_bonus", 9999.0))
		if _ball != null and _ball.get_effective_speed() >= threshold:
			fast_bonus = true
		var delta_hits := 2 if fast_bonus else 1
		var countered := rt.register_counter_progress(delta_hits)
		if countered:
			_handle_ability_countered(rt)
		else:
			_sync_zone_counter_badge(rt)
			_emit_status(rt)


## Extension points for Stage 4F-2+ Power-Up Denial, Corruption, and Weakness hooks.
func query_powerup_interaction_rules() -> Dictionary:
	var denied_ids: Array = []
	var corrupted_map: Dictionary = {}
	var weakness_ids: Array = []
	var rules := {
		"denied_ids": denied_ids,
		"corrupted_map": corrupted_map,
		"weakness_ids": weakness_ids,
	}
	if not is_enabled():
		return rules
	for rt in _runtimes:
		if rt.data == null or not rt.is_busy():
			continue
		for d_id in rt.data.get_denied_powerup_ids():
			if not denied_ids.has(d_id):
				denied_ids.append(d_id)
		var cmap := rt.data.get_corrupted_powerup_map()
		for k in cmap.keys():
			corrupted_map[k] = cmap[k]
		for w_id in rt.data.get_weakness_powerup_ids():
			if not weakness_ids.has(w_id):
				weakness_ids.append(w_id)
	return rules


func evaluate_powerup_weakness(power_up_data: PowerUpData) -> bool:
	if not is_enabled() or power_up_data == null or _paused:
		return false
	for rt in _runtimes:
		if rt.state == BossAbilityRuntime.AbilityState.ACTIVE and rt.data != null:
			if rt.data.get_weakness_powerup_ids().has(power_up_data.power_up_id):
				rt.enter_cooldown(true)
				_handle_ability_countered(rt)
				return true
	return false


func step_boss(delta: float, is_active_play: bool) -> void:
	if not is_enabled() or _paused or _terminated or delta <= 0.0:
		return

	# Step zone ambient visuals safely during active rallies.
	for z in _active_zones.values():
		var zone := z as BossZoneEffect
		if zone != null and is_instance_valid(zone) and is_active_play:
			zone.step_visual(delta)

	if not is_active_play:
		_restore_transient_actor_modifiers()
		return

	var any_non_idle_before := false
	for rt in _runtimes:
		if not rt.is_idle():
			any_non_idle_before = true
			break

	for rt in _runtimes:
		if rt.is_idle():
			continue
		var tr := rt.step(delta)
		if bool(tr["entered_cast"]):
			_on_entered_cast(rt)
		if bool(tr["entered_active"]):
			_on_entered_active(rt)
		if bool(tr["expired_to_cooldown"]):
			_on_expired_to_cooldown(rt)
		if bool(tr["finished_cooldown"]):
			_emit_status(rt)

		_sync_zone_progress(rt)
		_emit_status(rt)

	if not any_non_idle_before:
		_idle_wait_timer -= delta
		if _idle_wait_timer <= 0.0:
			if not _try_trigger_next_ability():
				_idle_wait_timer = 0.5

	_apply_active_zone_effects()
	_sync_ai_paddle_presentation()


func trigger_ability_by_id(ability_id: String, forced_pos: Vector2 = Vector2(-1.0, -1.0)) -> bool:
	if not is_enabled() or _paused or _terminated or _arena == null:
		return false
	var rt := get_ability_runtime(ability_id)
	if rt == null or not rt.is_idle() or rt.data == null:
		return false
	if not _can_activate_category(rt.data.category, rt.data):
		return false

	var rect := _resolve_zone_rect(rt.data, forced_pos)
	if not rt.begin_telegraph(rect.get_center(), rect, _current_phase_cfg):
		return false

	_idle_wait_timer = 1.5
	_spawn_telegraph_presentation(rt)
	ability_telegraphed.emit(rt.data, rt.target_position)
	_emit_status(rt)
	_sync_ai_paddle_presentation()
	return true


func clear_all() -> void:
	_paused = false
	_ball_was_in_zone = false
	for rt in _runtimes:
		rt.reset()
	for z in _active_zones.values():
		var zone := z as BossZoneEffect
		if zone != null and is_instance_valid(zone):
			if zone.get_parent() == self:
				remove_child(zone)
			zone.queue_free()
	_active_zones.clear()
	_restore_transient_actor_modifiers()
	if _ai_paddle != null:
		_ai_paddle.set_boss_visual_state("idle", 0.0)
	if _boss_data != null:
		_idle_wait_timer = maxf(_boss_data.initial_ability_delay, 0.5)
		_current_phase_cfg = _boss_data.resolve_phase_for_scores(0, 0)
		_current_phase_number = int(_current_phase_cfg.get("phase_number", 1))
	if is_enabled():
		_emit_primary_status()


func terminate_encounter(player_won: bool = false) -> void:
	if _terminated:
		return
	var defeated_boss := _boss_data
	_terminated = true
	_encounter_active = false
	clear_all()
	if player_won and defeated_boss != null:
		boss_defeated.emit(defeated_boss)


func _try_trigger_next_ability() -> bool:
	var candidates: Array[BossAbilityRuntime] = []
	for rt in _runtimes:
		if rt.data == null or not rt.is_idle():
			continue
		if rt.data.min_phase > _current_phase_number:
			continue
		if _can_activate_category(rt.data.category, rt.data):
			candidates.append(rt)
	if candidates.is_empty():
		return false

	var chosen := candidates[0]
	return trigger_ability_by_id(chosen.data.ability_id)


func _can_activate_category(category: int, ability_data: BossAbilityData) -> bool:
	for rt in _runtimes:
		if rt.is_busy() and rt.data != null:
			if not ability_data.can_overlap_with(rt.data.category) and not rt.data.can_overlap_with(category):
				return false
	return true


func _resolve_zone_rect(ability: BossAbilityData, forced_pos: Vector2 = Vector2(-1.0, -1.0)) -> Rect2:
	var arena_rect := _arena.get_playfield_rect() if _arena != null else Rect2(12.0, 100.0, 336.0, 516.0)
	var params := ability.effect_params
	var raw_size: Variant = params.get("size", Vector2(104.0, 128.0))
	var z_size: Vector2 = raw_size as Vector2 if raw_size is Vector2 else Vector2(104.0, 128.0)
	z_size.x = clampf(z_size.x, 48.0, maxf(arena_rect.size.x - MIN_ZONE_PADDLE_MARGIN_X * 2.0, 48.0))
	z_size.y = clampf(z_size.y, 48.0, maxf(arena_rect.size.y * 0.42, 48.0))

	var center := forced_pos
	if center.x < 0.0 or center.y < 0.0:
		var placement := int(params.get("placement_mode", BossAbilityData.ZonePlacementMode.PLAYER_HALF))
		var target_x := arena_rect.get_center().x
		match placement:
			BossAbilityData.ZonePlacementMode.PLAYER_HALF:
				var rel_x := clampf(float(params.get("rel_x", 0.34)), 0.22, 0.48)
				target_x = arena_rect.position.x + arena_rect.size.x * rel_x
			BossAbilityData.ZonePlacementMode.BOSS_HALF:
				var rel_bx := clampf(float(params.get("rel_x", 0.66)), 0.52, 0.78)
				target_x = arena_rect.position.x + arena_rect.size.x * rel_bx
			BossAbilityData.ZonePlacementMode.CUSTOM_REL:
				target_x = arena_rect.position.x + arena_rect.size.x * clampf(float(params.get("rel_x", 0.5)), 0.2, 0.8)

		# Rotate between upper-mid, center, and lower-mid lanes so clear bypass paths always remain.
		var lane_offsets := [0.0, -96.0, 96.0]
		var lane_offset: float = lane_offsets[_lane_cursor % lane_offsets.size()]
		_lane_cursor += 1
		center = Vector2(target_x, arena_rect.get_center().y + lane_offset)

	var min_cx := arena_rect.position.x + MIN_ZONE_PADDLE_MARGIN_X + z_size.x * 0.5
	var max_cx := arena_rect.end.x - MIN_ZONE_PADDLE_MARGIN_X - z_size.x * 0.5
	if min_cx > max_cx:
		min_cx = arena_rect.get_center().x
		max_cx = arena_rect.get_center().x
	var min_cy := arena_rect.position.y + MIN_ZONE_WALL_MARGIN_Y + z_size.y * 0.5
	var max_cy := arena_rect.end.y - MIN_ZONE_WALL_MARGIN_Y - z_size.y * 0.5
	if min_cy > max_cy:
		min_cy = arena_rect.get_center().y
		max_cy = arena_rect.get_center().y

	center.x = clampf(center.x, min_cx, max_cx)
	center.y = clampf(center.y, min_cy, max_cy)
	return Rect2(center - z_size * 0.5, z_size)


func _spawn_telegraph_presentation(rt: BossAbilityRuntime) -> void:
	if rt.data == null:
		return
	if rt.data.category == BossAbilityData.AbilityCategory.ZONE_TERRAIN:
		var ab_id := rt.data.ability_id
		_remove_zone(ab_id)
		var zone := BossZoneEffect.new()
		add_child(zone)
		zone.configure(rt.data, rt.target_rect, _reduced_effects)
		zone.set_telegraph_state(true, 0.0, "")
		_active_zones[ab_id] = zone


func _on_entered_cast(rt: BossAbilityRuntime) -> void:
	if rt.data == null:
		return
	ability_cast.emit(rt.data)


func _on_entered_active(rt: BossAbilityRuntime) -> void:
	if rt.data == null:
		return
	if rt.data.category == BossAbilityData.AbilityCategory.ZONE_TERRAIN:
		var zone := _active_zones.get(rt.data.ability_id, null) as BossZoneEffect
		if zone != null and is_instance_valid(zone):
			var counter_lbl := _format_counter_badge(rt)
			zone.set_telegraph_state(false, 0.0, counter_lbl)
	ability_activated.emit(rt.data, rt.target_rect)


func _on_expired_to_cooldown(rt: BossAbilityRuntime) -> void:
	if rt.data == null:
		return
	_remove_zone(rt.data.ability_id)
	_restore_transient_actor_modifiers()
	ability_ended.emit(rt.data, "expired")


func _handle_ability_countered(rt: BossAbilityRuntime) -> void:
	if rt.data == null:
		return
	_remove_zone(rt.data.ability_id)
	_restore_transient_actor_modifiers()
	ability_countered.emit(rt.data)
	ability_ended.emit(rt.data, "countered")
	_emit_status(rt)
	_sync_ai_paddle_presentation()


func _sync_zone_progress(rt: BossAbilityRuntime) -> void:
	if rt.data == null or rt.data.category != BossAbilityData.AbilityCategory.ZONE_TERRAIN:
		return
	var zone := _active_zones.get(rt.data.ability_id, null) as BossZoneEffect
	if zone == null or not is_instance_valid(zone):
		return
	var is_tel := rt.state == BossAbilityRuntime.AbilityState.TELEGRAPH or rt.state == BossAbilityRuntime.AbilityState.CAST
	zone.set_telegraph_state(is_tel, rt.get_progress_ratio(), _format_counter_badge(rt))


func _sync_zone_counter_badge(rt: BossAbilityRuntime) -> void:
	_sync_zone_progress(rt)


func _format_counter_badge(rt: BossAbilityRuntime) -> String:
	if rt.counter_target <= 0:
		return ""
	return "%d/%d" % [rt.counter_progress, rt.counter_target]


func _apply_active_zone_effects() -> void:
	if _ball == null or not _ball.is_active():
		_restore_transient_actor_modifiers()
		return

	var ball_speed_mult := 1.0
	var in_any_zone := false
	for z in _active_zones.values():
		var zone := z as BossZoneEffect
		if zone == null or not is_instance_valid(zone) or not zone.is_active_hazard():
			continue
		if zone.contains_point(_ball.global_position, _ball.ball_radius):
			in_any_zone = true
			ball_speed_mult *= zone.get_ball_speed_multiplier()

	_ball.set_boss_zone_speed_multiplier(ball_speed_mult)
	if in_any_zone and not _ball_was_in_zone and _ball.is_energy_ball_enabled():
		# Energy Ball interaction weakness hook when passing through active bio-zone.
		for rt in _runtimes:
			if rt.state == BossAbilityRuntime.AbilityState.ACTIVE and rt.data != null:
				if rt.data.get_weakness_powerup_ids().has("energy_ball"):
					rt.enter_cooldown(true)
					_handle_ability_countered(rt)
					break
	_ball_was_in_zone = in_any_zone


func _restore_transient_actor_modifiers() -> void:
	_ball_was_in_zone = false
	if _ball != null:
		_ball.reset_boss_modifiers()
	if _player_paddle != null:
		_player_paddle.reset_boss_modifiers()
	if _ai_paddle != null:
		_ai_paddle.reset_boss_modifiers()


func _remove_zone(ability_id: String) -> void:
	if not _active_zones.has(ability_id):
		return
	var zone := _active_zones[ability_id] as BossZoneEffect
	_active_zones.erase(ability_id)
	if zone != null and is_instance_valid(zone):
		if zone.get_parent() == self:
			remove_child(zone)
		zone.queue_free()


func _sync_ai_paddle_presentation() -> void:
	if _ai_paddle == null or not is_enabled():
		return
	var status := get_primary_status()
	var st_name := str(status.get("state_name", "IDLE")).to_lower()
	var prog := float(status.get("progress_ratio", 0.0))
	_ai_paddle.set_boss_visual_state(st_name, prog)


func _emit_primary_status() -> void:
	var status := get_primary_status()
	if not status.is_empty():
		ability_state_changed.emit(str(status.get("ability_id", "")), int(status.get("state", 0)), status)


func _emit_status(rt: BossAbilityRuntime) -> void:
	if rt == null or rt.data == null or not is_enabled():
		return
	var status := rt.to_status_dict()
	status["boss_name"] = _boss_data.display_name
	status["phase_number"] = _current_phase_number
	status["phase_name"] = get_current_phase_name()
	ability_state_changed.emit(rt.data.ability_id, rt.state, status)
