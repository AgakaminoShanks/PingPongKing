class_name CampaignObjectiveData
extends Resource
## Reusable data-driven objective & challenge definition for campaign levels.
## Separates objective configuration data from runtime evaluation logic so all
## 100 campaign levels and future worlds share one standardized framework.

enum ObjectiveType {
	STANDARD_VICTORY = 0,
	CLEAN_VICTORY = 1,
	TIMED_VICTORY = 2,
	COMEBACK_VICTORY = 3,
	PERFORMANCE_VICTORY = 4,
	RESERVED_UNSUPPORTED = 99,
}

@export var objective_id: String = ""
@export var objective_type: ObjectiveType = ObjectiveType.STANDARD_VICTORY
@export var display_name: String = "STANDARD VICTORY"
@export var description: String = "Win the match (First to 5)."
@export var target_score: int = 5
@export var max_opponent_score: int = -1
@export var time_limit_seconds: float = 0.0
@export var min_opponent_score_reached: int = 0
@export var min_margin: int = 0
@export var is_optional_bonus: bool = false
@export var modifiers: Dictionary = {}
@export var bonus_objective: Dictionary = {}


func is_supported() -> bool:
	return objective_type in [
		ObjectiveType.STANDARD_VICTORY,
		ObjectiveType.CLEAN_VICTORY,
		ObjectiveType.TIMED_VICTORY,
		ObjectiveType.COMEBACK_VICTORY,
		ObjectiveType.PERFORMANCE_VICTORY,
	]


func has_bonus_challenge() -> bool:
	return not bonus_objective.is_empty() and bool(bonus_objective.get("enabled", true))


func get_bonus_description() -> String:
	return str(bonus_objective.get("description", ""))


func to_dict() -> Dictionary:
	return {
		"objective_id": objective_id,
		"objective_type": objective_type,
		"display_name": display_name,
		"description": description,
		"target_score": target_score,
		"max_opponent_score": max_opponent_score,
		"time_limit_seconds": time_limit_seconds,
		"min_opponent_score_reached": min_opponent_score_reached,
		"min_margin": min_margin,
		"is_optional_bonus": is_optional_bonus,
		"modifiers": modifiers.duplicate(true),
		"bonus_objective": bonus_objective.duplicate(true),
	}


static func from_dict(raw: Dictionary, fallback_target_score: int = 5) -> CampaignObjectiveData:
	var obj := CampaignObjectiveData.new()
	obj.objective_id = str(raw.get("objective_id", ""))
	obj.objective_type = int(raw.get("objective_type", ObjectiveType.STANDARD_VICTORY)) as ObjectiveType
	obj.display_name = str(raw.get("display_name", _default_title_for_type(obj.objective_type)))
	obj.target_score = maxi(int(raw.get("target_score", fallback_target_score)), 1)
	obj.max_opponent_score = int(raw.get("max_opponent_score", -1))
	obj.time_limit_seconds = maxf(float(raw.get("time_limit_seconds", 0.0)), 0.0)
	obj.min_opponent_score_reached = maxi(int(raw.get("min_opponent_score_reached", 0)), 0)
	obj.min_margin = maxi(int(raw.get("min_margin", 0)), 0)
	obj.is_optional_bonus = bool(raw.get("is_optional_bonus", false))

	var mod_variant: Variant = raw.get("modifiers", {})
	if mod_variant is Dictionary:
		obj.modifiers = (mod_variant as Dictionary).duplicate(true)

	var bonus_variant: Variant = raw.get("bonus_objective", {})
	if bonus_variant is Dictionary:
		obj.bonus_objective = (bonus_variant as Dictionary).duplicate(true)

	var custom_desc := str(raw.get("description", ""))
	obj.description = custom_desc if not custom_desc.is_empty() else "Win the match (First to %d)." % obj.target_score
	return obj


static func _default_title_for_type(obj_type: ObjectiveType) -> String:
	match obj_type:
		ObjectiveType.CLEAN_VICTORY:
			return "CLEAN VICTORY"
		ObjectiveType.TIMED_VICTORY:
			return "TIMED VICTORY"
		ObjectiveType.COMEBACK_VICTORY:
			return "COMEBACK VICTORY"
		ObjectiveType.PERFORMANCE_VICTORY:
			return "PERFORMANCE VICTORY"
		ObjectiveType.RESERVED_UNSUPPORTED:
			return "UNSUPPORTED OBJECTIVE"
		_:
			return "STANDARD VICTORY"
