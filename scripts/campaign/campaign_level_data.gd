class_name CampaignLevelData
extends Resource
## Reusable data definition for a single campaign level slot.
## Holds level identity, difficulty, target score, objective config, opponent config,
## and unlock prerequisites without embedding gameplay scripts.

enum ObjectiveType {
	## Supported in Stage 4A match engine (first to target_score wins).
	WIN_MATCH,
	## Reserved metadata for later stages (not yet enforced by MatchController).
	WIN_WITH_SCORE_CAP,
	## Reserved metadata for later stages (not yet enforced by MatchController).
	WIN_QUICKLY,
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
@export var opponent_config: Dictionary = {}
@export var required_level_ids: Array[String] = []
@export var is_placeholder: bool = false


func is_objective_supported() -> bool:
	return objective_type == ObjectiveType.WIN_MATCH


func get_opponent_name() -> String:
	return str(opponent_config.get("name", "TRAINING BOT"))


func get_objective_description() -> String:
	var custom_desc := str(objective_config.get("description", ""))
	if not custom_desc.is_empty():
		return custom_desc
	return "Win the match (First to %d)" % target_score


func get_display_code() -> String:
	return "W%d-%02d" % [world_order, level_number]


func get_gameplay_config() -> Dictionary:
	return {
		"level_id": level_id,
		"world_id": world_id,
		"environment_id": environment_id,
		"target_score": maxi(target_score, 1),
		"opponent_name": get_opponent_name(),
		"ai_max_speed": float(opponent_config.get("ai_max_speed", 200.0)),
		"ai_reaction_smoothing": float(opponent_config.get("ai_reaction_smoothing", 9.0)),
		"ai_dead_zone": float(opponent_config.get("ai_dead_zone", 10.0)),
		"ball_starting_speed": float(opponent_config.get("ball_starting_speed", 220.0)),
		"ball_speed_increment": float(opponent_config.get("ball_speed_increment", 14.0)),
		"objective_type": objective_type,
		"objective_supported": is_objective_supported(),
		"objective_config": objective_config.duplicate(true),
	}
