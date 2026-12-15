class_name PowerUpEffect
extends RefCounted
## Runtime active power-up effect instance tracking duration, target side,
## shield charges, and expiration without modifying PowerUpData resources.

var data: PowerUpData
var target_side: int = 0
var collector_side: int = 0
var remaining_seconds: float = 0.0
var total_duration: float = 0.0
var charges_remaining: int = 0


func _init(p_data: PowerUpData, p_target_side: int, p_collector_side: int = 0) -> void:
	data = p_data
	target_side = p_target_side
	collector_side = p_collector_side
	total_duration = maxf(p_data.duration_seconds, 0.5) if p_data != null else 1.0
	remaining_seconds = total_duration
	charges_remaining = maxi(int(p_data.special_modifier.get("charges", 0)), 0) if p_data != null else 0


func get_power_up_id() -> String:
	return data.power_up_id if data != null else ""


func get_power_up_type() -> int:
	return data.power_up_type if data != null else -1


func refresh() -> void:
	remaining_seconds = total_duration
	if data != null and data.special_modifier.has("charges"):
		charges_remaining = maxi(int(data.special_modifier.get("charges", 1)), 1)


func consume_charge() -> bool:
	if charges_remaining <= 0:
		return false
	charges_remaining -= 1
	return charges_remaining <= 0


func step(delta: float) -> bool:
	if delta <= 0.0:
		return remaining_seconds <= 0.0
	remaining_seconds = maxf(remaining_seconds - delta, 0.0)
	return remaining_seconds <= 0.0


func get_progress_ratio() -> float:
	if total_duration <= 0.0:
		return 0.0
	return clampf(remaining_seconds / total_duration, 0.0, 1.0)


func to_hud_dict() -> Dictionary:
	var owner_tag := "BALL"
	if target_side < 0:
		owner_tag = "YOU"
	elif target_side > 0:
		owner_tag = "AI"
	return {
		"power_up_id": get_power_up_id(),
		"short_badge": data.short_badge if data != null else "PWR",
		"owner_tag": owner_tag,
		"target_side": target_side,
		"remaining_seconds": remaining_seconds,
		"total_duration": total_duration,
		"charges_remaining": charges_remaining,
		"color": data.primary_color if data != null else Color.WHITE,
	}
