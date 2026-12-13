class_name PowerUpCatalog
extends RefCounted
## Central definition catalog for all PingPongKing power-ups.
## Provides balanced defaults across all 7 initial power-up types and lookup helpers
## reusable across all campaign worlds.


static func get_all_ids() -> Array[String]:
	return [
		"paddle_expansion",
		"paddle_reduction",
		"paddle_boost",
		"speed_boost",
		"slow_ball",
		"energy_shield",
		"energy_ball",
	]


static func build_all() -> Dictionary:
	var catalog: Dictionary = {}
	for spec in _get_definitions():
		var data := PowerUpData.from_dict(spec)
		catalog[data.power_up_id] = data
	return catalog


static func get_power_up(power_up_id: String) -> PowerUpData:
	var all := build_all()
	return all.get(power_up_id, null) as PowerUpData


static func get_filtered(allowed_ids: Array = []) -> Array[PowerUpData]:
	var all := build_all()
	var results: Array[PowerUpData] = []
	if allowed_ids.is_empty():
		for id_str in get_all_ids():
			var item := all.get(id_str, null) as PowerUpData
			if item != null:
				results.append(item)
		return results

	for id_variant in allowed_ids:
		var key := str(id_variant)
		var item := all.get(key, null) as PowerUpData
		if item != null and not results.has(item):
			results.append(item)
	return results


static func _get_definitions() -> Array[Dictionary]:
	return [
		{
			"power_up_id": "paddle_expansion",
			"power_up_type": PowerUpData.PowerUpType.PADDLE_EXPANSION,
			"display_name": "PADDLE EXPANSION",
			"short_badge": "WIDE+",
			"description": "Increases collector paddle height by 40%.",
			"icon_symbol": "+",
			"target_scope": PowerUpData.TargetScope.COLLECTOR_PADDLE,
			"duration_seconds": 7.0,
			"multiplier": 1.4,
			"opposing_ids": ["paddle_reduction"],
			"stack_policy": PowerUpData.StackPolicy.REFRESH_DURATION,
			"spawn_weight": 1.0,
			"primary_color": Color(0.133333, 0.827451, 0.933333, 1),
			"accent_color": Color(0.82, 0.98, 1.0, 1),
		},
		{
			"power_up_id": "paddle_reduction",
			"power_up_type": PowerUpData.PowerUpType.PADDLE_REDUCTION,
			"display_name": "PADDLE REDUCTION",
			"short_badge": "SHRINK",
			"description": "Shrinks opponent paddle height by 30%.",
			"icon_symbol": "-",
			"target_scope": PowerUpData.TargetScope.OPPONENT_PADDLE,
			"duration_seconds": 6.5,
			"multiplier": 0.7,
			"opposing_ids": ["paddle_expansion"],
			"stack_policy": PowerUpData.StackPolicy.REFRESH_DURATION,
			"spawn_weight": 0.85,
			"primary_color": Color(0.956863, 0.247059, 0.368627, 1),
			"accent_color": Color(1.0, 0.8, 0.84, 1),
		},
		{
			"power_up_id": "paddle_boost",
			"power_up_type": PowerUpData.PowerUpType.PADDLE_BOOST,
			"display_name": "PADDLE BOOST",
			"short_badge": "P-SPD+",
			"description": "Increases collector paddle speed by 35%.",
			"icon_symbol": ">>",
			"target_scope": PowerUpData.TargetScope.COLLECTOR_PADDLE,
			"duration_seconds": 6.5,
			"multiplier": 1.35,
			"opposing_ids": [],
			"stack_policy": PowerUpData.StackPolicy.REFRESH_DURATION,
			"spawn_weight": 1.0,
			"primary_color": Color(0.984314, 0.74902, 0.141176, 1),
			"accent_color": Color(1.0, 0.95, 0.72, 1),
		},
		{
			"power_up_id": "speed_boost",
			"power_up_type": PowerUpData.PowerUpType.SPEED_BOOST,
			"display_name": "SPEED BOOST",
			"short_badge": "B-FAST",
			"description": "Boosts ball velocity by 28% temporarily.",
			"icon_symbol": ">>>",
			"target_scope": PowerUpData.TargetScope.BALL,
			"duration_seconds": 6.0,
			"multiplier": 1.28,
			"opposing_ids": ["slow_ball"],
			"stack_policy": PowerUpData.StackPolicy.REFRESH_DURATION,
			"spawn_weight": 0.95,
			"primary_color": Color(0.976471, 0.45098, 0.0862745, 1),
			"accent_color": Color(1.0, 0.88, 0.72, 1),
		},
		{
			"power_up_id": "slow_ball",
			"power_up_type": PowerUpData.PowerUpType.SLOW_BALL,
			"display_name": "SLOW BALL",
			"short_badge": "B-SLOW",
			"description": "Reduces ball velocity by 24% for tactical control.",
			"icon_symbol": "~",
			"target_scope": PowerUpData.TargetScope.BALL,
			"duration_seconds": 6.0,
			"multiplier": 0.76,
			"opposing_ids": ["speed_boost", "energy_ball"],
			"stack_policy": PowerUpData.StackPolicy.REFRESH_DURATION,
			"spawn_weight": 0.95,
			"primary_color": Color(0.380392, 0.647059, 0.980392, 1),
			"accent_color": Color(0.86, 0.94, 1.0, 1),
		},
		{
			"power_up_id": "energy_shield",
			"power_up_type": PowerUpData.PowerUpType.ENERGY_SHIELD,
			"display_name": "ENERGY SHIELD",
			"short_badge": "SHIELD",
			"description": "Generates a 1-hit goal barrier for the collector.",
			"icon_symbol": "[#]",
			"target_scope": PowerUpData.TargetScope.ARENA_DEFENSE,
			"duration_seconds": 8.0,
			"multiplier": 1.0,
			"special_modifier": {"charges": 1},
			"opposing_ids": [],
			"stack_policy": PowerUpData.StackPolicy.REFRESH_DURATION,
			"spawn_weight": 0.85,
			"primary_color": Color(0.203922, 0.827451, 0.6, 1),
			"accent_color": Color(0.8, 1.0, 0.92, 1),
		},
		{
			"power_up_id": "energy_ball",
			"power_up_type": PowerUpData.PowerUpType.ENERGY_BALL,
			"display_name": "ENERGY BALL",
			"short_badge": "E-BALL",
			"description": "Charges the ball with plasma glow and extra strike speed.",
			"icon_symbol": "*",
			"target_scope": PowerUpData.TargetScope.BALL,
			"duration_seconds": 6.5,
			"multiplier": 1.18,
			"special_modifier": {"hit_speed_bonus": 14.0},
			"opposing_ids": ["slow_ball"],
			"stack_policy": PowerUpData.StackPolicy.REFRESH_DURATION,
			"spawn_weight": 0.9,
			"primary_color": Color(0.85098, 0.27451, 0.937255, 1),
			"accent_color": Color(0.98, 0.84, 1.0, 1),
		},
	]
