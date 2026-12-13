class_name BossData
extends Resource
## Reusable encounter configuration for a PingPongKing campaign boss.
## Encapsulates boss identity, world/level linkage, visual styling, phases,
## and ability loadout without coupling to Pong physics or save persistence.

@export var boss_id: String = ""
@export var display_name: String = ""
@export var subtitle: String = ""
@export var world_id: String = ""
@export var level_id: String = ""
@export var initial_ability_delay: float = 3.0
@export var visual_profile: Dictionary = {}
@export var phases: Array[Dictionary] = []
@export var abilities: Array[BossAbilityData] = []
@export var encounter_config: Dictionary = {}


func resolve_phase_for_scores(player_score: int, ai_score: int) -> Dictionary:
	var best_phase := {
		"phase_number": 1,
		"phase_name": "PHASE 1",
		"min_max_score": 0,
		"cooldown_scale": 1.0,
		"telegraph_scale": 1.0,
		"duration_scale": 1.0,
	}
	var peak_score := maxi(player_score, ai_score)
	var highest_threshold := -1
	for phase_variant in phases:
		if not (phase_variant is Dictionary):
			continue
		var phase_dict := phase_variant as Dictionary
		var threshold := int(phase_dict.get("min_max_score", 0))
		if peak_score >= threshold and threshold >= highest_threshold:
			highest_threshold = threshold
			best_phase = phase_dict.duplicate(true)
	return best_phase


func get_ability_by_id(ability_id: String) -> BossAbilityData:
	for ab in abilities:
		if ab != null and ab.ability_id == ability_id:
			return ab
	return null


func get_abilities_for_phase(phase_number: int) -> Array[BossAbilityData]:
	var available: Array[BossAbilityData] = []
	for ab in abilities:
		if ab != null and ab.min_phase <= phase_number:
			available.append(ab)
	return available


func to_dict() -> Dictionary:
	var ab_dicts: Array[Dictionary] = []
	for ab in abilities:
		if ab != null:
			ab_dicts.append(ab.to_dict())
	return {
		"boss_id": boss_id,
		"display_name": display_name,
		"subtitle": subtitle,
		"world_id": world_id,
		"level_id": level_id,
		"initial_ability_delay": initial_ability_delay,
		"visual_profile": visual_profile.duplicate(true),
		"phases": phases.duplicate(true),
		"abilities": ab_dicts,
		"encounter_config": encounter_config.duplicate(true),
	}


static func from_dict(raw: Dictionary) -> BossData:
	var boss := BossData.new()
	boss.boss_id = str(raw.get("boss_id", ""))
	boss.display_name = str(raw.get("display_name", "BOSS"))
	boss.subtitle = str(raw.get("subtitle", ""))
	boss.world_id = str(raw.get("world_id", ""))
	boss.level_id = str(raw.get("level_id", ""))
	boss.initial_ability_delay = maxf(float(raw.get("initial_ability_delay", 3.0)), 0.5)
	if raw.get("visual_profile", null) is Dictionary:
		boss.visual_profile = (raw["visual_profile"] as Dictionary).duplicate(true)

	var ph_arr: Array[Dictionary] = []
	var raw_phases: Variant = raw.get("phases", [])
	if raw_phases is Array:
		for ph in (raw_phases as Array):
			if ph is Dictionary:
				ph_arr.append((ph as Dictionary).duplicate(true))
	boss.phases = ph_arr

	var ab_arr: Array[BossAbilityData] = []
	var raw_abilities: Variant = raw.get("abilities", [])
	if raw_abilities is Array:
		for ab_item in (raw_abilities as Array):
			if ab_item is BossAbilityData:
				ab_arr.append(ab_item as BossAbilityData)
			elif ab_item is Dictionary:
				ab_arr.append(BossAbilityData.from_dict(ab_item as Dictionary))
	boss.abilities = ab_arr

	if raw.get("encounter_config", null) is Dictionary:
		boss.encounter_config = (raw["encounter_config"] as Dictionary).duplicate(true)
	return boss
