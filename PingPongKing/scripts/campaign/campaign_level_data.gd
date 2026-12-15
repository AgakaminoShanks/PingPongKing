class_name CampaignLevelData
extends Resource
## Reusable data definition for a single campaign level slot.
## Holds level identity, difficulty, target score, structured objective data,
## opponent config, and unlock prerequisites without embedding gameplay scripts.

enum ObjectiveType {
	## Standard first-to-target-score win.
	WIN_MATCH,
	## Clean Victory: win while capping opponent score.
	WIN_WITH_SCORE_CAP,
	## Timed Victory: win before active play timer expires.
	WIN_QUICKLY,
	## Comeback Victory: win after opponent reaches a minimum score threshold.
	COMEBACK_VICTORY,
	## Performance Victory: win while meeting margin/combined performance requirements.
	PERFORMANCE_VICTORY,
	## Explicit unsupported placeholder for testing/metadata guards.
	RESERVED_UNSUPPORTED = 99,
}

@export var level_id: String = ""
@export var world_id: String = ""
@export var world_order: int = 1
@export var level_number: int = 1
@export var level_name: String = ""
@export var difficulty: int = 1
@export var target_score: int = 5
@export var environment_id: String = ""
@export var objective_type: ObjectiveType = ObjectiveType.WIN_MATCH
@export var objective_config: Dictionary = {}
@export var objective_data: CampaignObjectiveData
@export var opponent_config: Dictionary = {}
@export var powerup_config: Dictionary = {}
@export var rally_acceleration_config: Dictionary = {}
@export var environment_mechanic_config: Dictionary = {}
@export var boss_id: String = ""
@export var required_level_ids: Array[String] = []
@export var is_placeholder: bool = false


func is_objective_supported() -> bool:
	if objective_data != null:
		return objective_data.is_supported()
	return objective_type in [
		ObjectiveType.WIN_MATCH,
		ObjectiveType.WIN_WITH_SCORE_CAP,
		ObjectiveType.WIN_QUICKLY,
		ObjectiveType.COMEBACK_VICTORY,
		ObjectiveType.PERFORMANCE_VICTORY,
	]


func get_objective_data() -> CampaignObjectiveData:
	if objective_data != null:
		return objective_data
	var mapped_type := _map_level_enum_to_objective_enum(objective_type)
	var cfg := objective_config.duplicate(true)
	cfg["objective_type"] = mapped_type
	if not cfg.has("objective_id") or str(cfg["objective_id"]).is_empty():
		cfg["objective_id"] = "%s_obj" % (level_id if not level_id.is_empty() else "custom")
	cfg["target_score"] = maxi(int(cfg.get("target_score", target_score)), 1)
	return CampaignObjectiveData.from_dict(cfg, target_score)


func get_opponent_name() -> String:
	return str(opponent_config.get("name", "TRAINING BOT"))


func get_objective_title() -> String:
	var obj := get_objective_data()
	return obj.display_name if obj != null else "STANDARD VICTORY"


func get_objective_description() -> String:
	if objective_data != null and not objective_data.description.is_empty():
		return objective_data.description
	var custom_desc := str(objective_config.get("description", ""))
	if not custom_desc.is_empty():
		return custom_desc
	return "Win the match (First to %d)" % target_score


func get_display_code() -> String:
	return "W%d-%02d" % [world_order, level_number]


func get_powerup_config() -> Dictionary:
	var enabled := bool(powerup_config.get("enabled", false))
	var allowed: Array[String] = []
	var raw_allowed: Variant = powerup_config.get("allowed_types", [])
	if raw_allowed is Array:
		for item in (raw_allowed as Array):
			var id_str := str(item)
			if not id_str.is_empty() and not allowed.has(id_str):
				allowed.append(id_str)
	return {
		"enabled": enabled,
		"spawn_probability": clampf(float(powerup_config.get("spawn_probability", 0.45 if enabled else 0.0)), 0.0, 1.0),
		"spawn_cooldown": maxf(float(powerup_config.get("spawn_cooldown", 7.5)), 1.0),
		"initial_delay": maxf(float(powerup_config.get("initial_delay", 3.5)), 0.5),
		"max_simultaneous_pickups": clampi(int(powerup_config.get("max_simultaneous_pickups", 1)), 1, 2),
		"allowed_types": allowed,
	}


func is_powerups_enabled() -> bool:
	return bool(powerup_config.get("enabled", false))


func get_rally_acceleration_config() -> Dictionary:
	var enabled := bool(rally_acceleration_config.get("enabled", false))
	return {
		"enabled": enabled,
		"start_delay_seconds": clampf(float(rally_acceleration_config.get("start_delay_seconds", 0.65)), 0.0, 5.0),
		"accel_per_second": clampf(float(rally_acceleration_config.get("accel_per_second", 0.045 if enabled else 0.0)), 0.0, 0.25),
		"max_multiplier": clampf(float(rally_acceleration_config.get("max_multiplier", 1.45 if enabled else 1.0)), 1.0, 1.85),
		"max_speed_cap": clampf(float(rally_acceleration_config.get("max_speed_cap", 390.0)), 180.0, 480.0),
		"primary_color": rally_acceleration_config.get("primary_color", Color(1.0, 0.88, 0.16, 1.0)),
		"secondary_color": rally_acceleration_config.get("secondary_color", Color(0.18, 0.92, 1.0, 1.0)),
	}


func has_rally_acceleration() -> bool:
	return bool(rally_acceleration_config.get("enabled", false))


func get_environment_mechanic_config() -> Dictionary:
	var enabled := bool(environment_mechanic_config.get("enabled", false))
	var hazard_type := str(environment_mechanic_config.get("hazard_type", "power_grid_surge" if enabled else ""))
	var active_dur := maxf(float(environment_mechanic_config.get("active_duration", environment_mechanic_config.get("surge_duration", 2.5))), 0.2)
	var default_mult := 1.0 if (hazard_type == "arc_discharge" or hazard_type == "magnetic_field") else (1.15 if enabled else 1.0)
	var default_name := "POWER GRID SURGE"
	if hazard_type == "arc_discharge":
		default_name = "ARC DISCHARGE"
	elif hazard_type == "magnetic_field":
		default_name = "STATIC CLING"
	var raw_size: Variant = environment_mechanic_config.get("zone_size", Vector2(88.0, 116.0))
	var zone_size: Vector2 = raw_size as Vector2 if raw_size is Vector2 else Vector2(88.0, 116.0)
	var raw_offsets: Variant = environment_mechanic_config.get("zone_y_offsets", [-110.0, 110.0])
	var y_offsets: Array = []
	if raw_offsets is Array:
		for item in (raw_offsets as Array):
			y_offsets.append(float(item))
	if y_offsets.is_empty():
		y_offsets = [-110.0, 110.0]
	return {
		"enabled": enabled,
		"hazard_type": hazard_type,
		"display_name": str(environment_mechanic_config.get("display_name", default_name)),
		"initial_delay": maxf(float(environment_mechanic_config.get("initial_delay", 8.0)), 0.5),
		"warning_duration": maxf(float(environment_mechanic_config.get("warning_duration", 1.5)), 0.2),
		"active_duration": active_dur,
		"surge_duration": active_dur,
		"recovery_duration": maxf(float(environment_mechanic_config.get("recovery_duration", 7.0)), 0.5),
		"ball_speed_multiplier": clampf(float(environment_mechanic_config.get("ball_speed_multiplier", default_mult)), 0.5, 1.75),
		"zone_size": zone_size,
		"zone_rel_x": clampf(float(environment_mechanic_config.get("zone_rel_x", 0.50)), 0.25, 0.75),
		"zone_y_offsets": y_offsets,
		"deflection_base_deg": clampf(float(environment_mechanic_config.get("deflection_base_deg", 24.0)), 5.0, 40.0),
		"deflection_offset_deg": clampf(float(environment_mechanic_config.get("deflection_offset_deg", 10.0)), 0.0, 20.0),
		"max_deflection_angle_deg": clampf(float(environment_mechanic_config.get("max_deflection_angle_deg", 50.0)), 20.0, 56.0),
		"magnetic_field_radius": clampf(float(environment_mechanic_config.get("magnetic_field_radius", 72.0)), 40.0, 120.0),
		"magnetic_turn_rate_deg_per_sec": clampf(float(environment_mechanic_config.get("magnetic_turn_rate_deg_per_sec", 32.0)), 5.0, 90.0),
		"max_magnetic_deviation_deg": clampf(float(environment_mechanic_config.get("max_magnetic_deviation_deg", 18.0)), 1.0, 30.0),
		"max_magnetic_angle_deg": clampf(float(environment_mechanic_config.get("max_magnetic_angle_deg", 50.0)), 20.0, 56.0),
		"primary_color": environment_mechanic_config.get("primary_color", Color(1.0, 0.88, 0.16, 1.0)),
		"secondary_color": environment_mechanic_config.get("secondary_color", Color(0.18, 0.92, 1.0, 1.0)),
	}


func has_environment_mechanic() -> bool:
	return bool(environment_mechanic_config.get("enabled", false))


func has_boss() -> bool:
	return not boss_id.is_empty()


func get_boss_data() -> BossData:
	if boss_id.is_empty():
		return null
	return BossCatalog.get_boss(boss_id)


func get_gameplay_config() -> Dictionary:
	var obj := get_objective_data()
	return {
		"level_id": level_id,
		"world_id": world_id,
		"environment_id": environment_id,
		"target_score": maxi(target_score, 1),
		"opponent_name": get_opponent_name(),
		"boss_id": boss_id,
		"ai_max_speed": float(opponent_config.get("ai_max_speed", 200.0)),
		"ai_reaction_smoothing": float(opponent_config.get("ai_reaction_smoothing", 9.0)),
		"ai_dead_zone": float(opponent_config.get("ai_dead_zone", 10.0)),
		"ai_reaction_delay": float(opponent_config.get("ai_reaction_delay", 0.0)),
		"ai_prediction_accuracy": float(opponent_config.get("ai_prediction_accuracy", 0.0)),
		"ai_mistake_probability": float(opponent_config.get("ai_mistake_probability", 0.0)),
		"ball_starting_speed": float(opponent_config.get("ball_starting_speed", 220.0)),
		"ball_speed_increment": float(opponent_config.get("ball_speed_increment", 14.0)),
		"objective_type": objective_type,
		"objective_supported": is_objective_supported(),
		"objective_config": objective_config.duplicate(true),
		"objective_data": obj.to_dict() if obj != null else {},
		"powerup_config": get_powerup_config(),
		"rally_acceleration_config": get_rally_acceleration_config(),
		"environment_mechanic_config": get_environment_mechanic_config(),
	}


static func _map_level_enum_to_objective_enum(lvl_type: ObjectiveType) -> int:
	match lvl_type:
		ObjectiveType.WIN_WITH_SCORE_CAP:
			return CampaignObjectiveData.ObjectiveType.CLEAN_VICTORY
		ObjectiveType.WIN_QUICKLY:
			return CampaignObjectiveData.ObjectiveType.TIMED_VICTORY
		ObjectiveType.COMEBACK_VICTORY:
			return CampaignObjectiveData.ObjectiveType.COMEBACK_VICTORY
		ObjectiveType.PERFORMANCE_VICTORY:
			return CampaignObjectiveData.ObjectiveType.PERFORMANCE_VICTORY
		ObjectiveType.RESERVED_UNSUPPORTED:
			return CampaignObjectiveData.ObjectiveType.RESERVED_UNSUPPORTED
		_:
			return CampaignObjectiveData.ObjectiveType.STANDARD_VICTORY
