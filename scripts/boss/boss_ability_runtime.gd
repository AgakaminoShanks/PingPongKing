class_name BossAbilityRuntime
extends RefCounted
## Runtime state machine tracking a single boss ability across the canonical
## five-stage loop: IDLE -> TELEGRAPH -> CAST -> ACTIVE -> COOLDOWN -> IDLE.
## Keeps timers, counter progress, and phase scaling deterministic and pause-safe.

enum AbilityState {
	IDLE = 0,
	TELEGRAPH = 1,
	CAST = 2,
	ACTIVE = 3,
	COOLDOWN = 4,
}

var data: BossAbilityData
var state: AbilityState = AbilityState.IDLE
var state_timer: float = 0.0
var state_duration: float = 0.0
var target_position: Vector2 = Vector2.ZERO
var target_rect: Rect2 = Rect2()
var counter_progress: int = 0
var counter_target: int = 0
var was_countered: bool = false
var modifier_buff_active: bool = false
var modifier_consumed: bool = false
var activation_id: int = 0

var _telegraph_scale: float = 1.0
var _duration_scale: float = 1.0
var _cooldown_scale: float = 1.0


func _init(ability_data: BossAbilityData = null) -> void:
	data = ability_data
	reset()


func reset() -> void:
	state = AbilityState.IDLE
	state_timer = 0.0
	state_duration = 0.0
	target_position = Vector2.ZERO
	target_rect = Rect2()
	counter_progress = 0
	counter_target = _resolve_counter_target()
	was_countered = false
	modifier_buff_active = false
	modifier_consumed = false


func is_idle() -> bool:
	return state == AbilityState.IDLE


func is_busy() -> bool:
	return state in [AbilityState.TELEGRAPH, AbilityState.CAST, AbilityState.ACTIVE]


func is_on_cooldown() -> bool:
	return state == AbilityState.COOLDOWN


func begin_telegraph(pos: Vector2, rect: Rect2, phase_cfg: Dictionary = {}) -> bool:
	if data == null or state != AbilityState.IDLE:
		return false
	_telegraph_scale = clampf(float(phase_cfg.get("telegraph_scale", 1.0)), 0.5, 2.0)
	_duration_scale = clampf(float(phase_cfg.get("duration_scale", 1.0)), 0.5, 2.0)
	_cooldown_scale = clampf(float(phase_cfg.get("cooldown_scale", 1.0)), 0.5, 2.0)

	target_position = pos
	target_rect = rect
	counter_progress = 0
	counter_target = _resolve_counter_target()
	was_countered = false
	modifier_buff_active = false
	modifier_consumed = false
	activation_id += 1

	state = AbilityState.TELEGRAPH
	state_duration = maxf(data.telegraph_duration * _telegraph_scale, 0.25)
	state_timer = state_duration
	return true


func step(delta: float) -> Dictionary:
	var events := {
		"entered_cast": false,
		"entered_active": false,
		"expired_to_cooldown": false,
		"finished_cooldown": false,
	}
	if data == null or delta <= 0.0 or state == AbilityState.IDLE:
		return events

	state_timer -= delta
	if state_timer > 0.0:
		return events

	match state:
		AbilityState.TELEGRAPH:
			state = AbilityState.CAST
			state_duration = maxf(data.cast_duration, 0.0)
			state_timer = state_duration
			events["entered_cast"] = true
			if state_duration <= 0.0:
				state = AbilityState.ACTIVE
				state_duration = maxf(data.active_duration * _duration_scale, 0.5)
				state_timer = state_duration
				events["entered_active"] = true
		AbilityState.CAST:
			state = AbilityState.ACTIVE
			state_duration = maxf(data.active_duration * _duration_scale, 0.5)
			state_timer = state_duration
			events["entered_active"] = true
		AbilityState.ACTIVE:
			enter_cooldown(false)
			events["expired_to_cooldown"] = true
		AbilityState.COOLDOWN:
			state = AbilityState.IDLE
			state_timer = 0.0
			state_duration = 0.0
			events["finished_cooldown"] = true

	return events


func register_counter_progress(amount: int = 1) -> bool:
	if state != AbilityState.ACTIVE or counter_target <= 0 or amount <= 0:
		return false
	counter_progress += amount
	if counter_progress >= counter_target:
		enter_cooldown(true)
		return true
	return false


func mark_modifier_consumed() -> void:
	modifier_consumed = true


func begin_modifier_buff_window(duration_sec: float) -> void:
	if data == null or state != AbilityState.ACTIVE:
		return
	modifier_consumed = true
	modifier_buff_active = true
	state_duration = maxf(duration_sec * _duration_scale, 0.2)
	state_timer = state_duration


func enter_cooldown(countered: bool = false) -> void:
	if data == null:
		reset()
		return
	was_countered = countered
	modifier_buff_active = false
	modifier_consumed = false
	state = AbilityState.COOLDOWN
	state_duration = maxf(data.cooldown_duration * _cooldown_scale, 0.5)
	state_timer = state_duration


func get_state_name() -> String:
	match state:
		AbilityState.TELEGRAPH:
			return "TELEGRAPH"
		AbilityState.CAST:
			return "CAST"
		AbilityState.ACTIVE:
			return "ACTIVE"
		AbilityState.COOLDOWN:
			return "COOLDOWN"
		_:
			return "IDLE"


func get_progress_ratio() -> float:
	if state_duration <= 0.0:
		return 0.0
	return clampf(1.0 - (state_timer / state_duration), 0.0, 1.0)


func to_status_dict() -> Dictionary:
	return {
		"ability_id": data.ability_id if data != null else "",
		"display_name": data.display_name if data != null else "",
		"category": data.category if data != null else 0,
		"state": state,
		"state_name": get_state_name(),
		"remaining_seconds": maxf(state_timer, 0.0),
		"state_duration": state_duration,
		"progress_ratio": get_progress_ratio(),
		"counter_progress": counter_progress,
		"counter_target": counter_target,
		"counter_hint": data.counter_hint if data != null else "",
		"was_countered": was_countered,
		"modifier_buff_active": modifier_buff_active,
		"modifier_consumed": modifier_consumed,
		"activation_id": activation_id,
	}


func _resolve_counter_target() -> int:
	if data == null:
		return 0
	return maxi(int(data.counter_params.get("required_player_returns", 0)), 0)
