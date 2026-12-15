class_name BossAbilityData
extends Resource
## Reusable data-driven definition for a single PingPongKing boss ability.
## Supports the four master ability categories (Ball Modifier, Zone/Terrain,
## Paddle Debuff, Environmental), five-stage ability loop metadata (Tell, Cast,
## Effect, Counter, Cooldown), and future power-up interaction hooks.

enum AbilityCategory {
	BALL_MODIFIER = 0,
	ZONE_TERRAIN = 1,
	PADDLE_DEBUFF = 2,
	ENVIRONMENTAL = 3,
}

enum ZonePlacementMode {
	CENTER_BAND = 0,
	PLAYER_HALF = 1,
	BOSS_HALF = 2,
	CUSTOM_REL = 3,
}

enum PowerUpInteractionType {
	NONE = 0,
	DENIAL = 1,
	CORRUPTION = 2,
	WEAKNESS = 3,
}

@export var ability_id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var category: AbilityCategory = AbilityCategory.ZONE_TERRAIN
@export var telegraph_duration: float = 1.4
@export var cast_duration: float = 0.15
@export var active_duration: float = 5.5
@export var cooldown_duration: float = 7.5
@export var min_phase: int = 1
@export var weight: float = 1.0
@export var allow_overlap_categories: Array[int] = []
@export var effect_params: Dictionary = {}
@export var counter_hint: String = ""
@export var counter_type: String = "paddle_returns"
@export var counter_params: Dictionary = {}
## Metadata hooks for Stage 4F-2+ Power-Up interactions (Denial, Corruption, Weakness).
@export var powerup_interactions: Dictionary = {}


func can_overlap_with(other_category: int) -> bool:
	return allow_overlap_categories.has(other_category)


func get_weakness_powerup_ids() -> Array[String]:
	var ids: Array[String] = []
	var raw: Variant = powerup_interactions.get("weakness_powerup_ids", [])
	if raw is Array:
		for item in (raw as Array):
			var id_str := str(item)
			if not id_str.is_empty() and not ids.has(id_str):
				ids.append(id_str)
	return ids


func get_denied_powerup_ids() -> Array[String]:
	var ids: Array[String] = []
	var raw: Variant = powerup_interactions.get("denial_powerup_ids", [])
	if raw is Array:
		for item in (raw as Array):
			var id_str := str(item)
			if not id_str.is_empty() and not ids.has(id_str):
				ids.append(id_str)
	return ids


func get_corrupted_powerup_map() -> Dictionary:
	var raw: Variant = powerup_interactions.get("corruption_map", {})
	return (raw as Dictionary).duplicate(true) if raw is Dictionary else {}


func to_dict() -> Dictionary:
	return {
		"ability_id": ability_id,
		"display_name": display_name,
		"description": description,
		"category": category,
		"telegraph_duration": telegraph_duration,
		"cast_duration": cast_duration,
		"active_duration": active_duration,
		"cooldown_duration": cooldown_duration,
		"min_phase": min_phase,
		"weight": weight,
		"allow_overlap_categories": allow_overlap_categories.duplicate(),
		"effect_params": effect_params.duplicate(true),
		"counter_hint": counter_hint,
		"counter_type": counter_type,
		"counter_params": counter_params.duplicate(true),
		"powerup_interactions": powerup_interactions.duplicate(true),
	}


static func from_dict(raw: Dictionary) -> BossAbilityData:
	var ab := BossAbilityData.new()
	ab.ability_id = str(raw.get("ability_id", ""))
	ab.display_name = str(raw.get("display_name", "BOSS ABILITY"))
	ab.description = str(raw.get("description", ""))
	ab.category = int(raw.get("category", AbilityCategory.ZONE_TERRAIN)) as AbilityCategory
	ab.telegraph_duration = clampf(float(raw.get("telegraph_duration", 1.4)), 0.3, 6.0)
	ab.cast_duration = clampf(float(raw.get("cast_duration", 0.15)), 0.0, 2.0)
	ab.active_duration = clampf(float(raw.get("active_duration", 5.5)), 0.5, 20.0)
	ab.cooldown_duration = clampf(float(raw.get("cooldown_duration", 7.5)), 1.0, 30.0)
	ab.min_phase = maxi(int(raw.get("min_phase", 1)), 1)
	ab.weight = maxf(float(raw.get("weight", 1.0)), 0.0)

	var overlap_raw: Variant = raw.get("allow_overlap_categories", [])
	var overlap_arr: Array[int] = []
	if overlap_raw is Array:
		for item in (overlap_raw as Array):
			overlap_arr.append(int(item))
	ab.allow_overlap_categories = overlap_arr

	if raw.get("effect_params", null) is Dictionary:
		ab.effect_params = (raw["effect_params"] as Dictionary).duplicate(true)
	ab.counter_hint = str(raw.get("counter_hint", ""))
	ab.counter_type = str(raw.get("counter_type", "paddle_returns"))
	if raw.get("counter_params", null) is Dictionary:
		ab.counter_params = (raw["counter_params"] as Dictionary).duplicate(true)
	if raw.get("powerup_interactions", null) is Dictionary:
		ab.powerup_interactions = (raw["powerup_interactions"] as Dictionary).duplicate(true)
	return ab
