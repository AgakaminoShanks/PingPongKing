class_name BossCatalog
extends RefCounted
## Central registry of campaign boss definitions.
## Stage 4F-1 defines the World 1 vertical slice boss XENO-ORB (w1_l10),
## using the shared BossData / BossAbilityData resource schema.

const XENO_ORB_ID: String = "xeno_orb"
const VOLTBERUS_ID: String = "voltberus"


static func _get_definitions() -> Dictionary:
	return {
		XENO_ORB_ID: {
			"boss_id": XENO_ORB_ID,
			"display_name": "XENO-ORB",
			"subtitle": "THE XENO OVERLORD",
			"world_id": "world_01",
			"level_id": "w1_l10",
			"initial_ability_delay": 3.0,
			"visual_profile": {
				"style": "xeno_orb",
				"primary_color": Color(0.24, 0.92, 0.45, 1),
				"secondary_color": Color(0.66, 0.28, 0.96, 1),
				"eye_color": Color(0.75, 1.0, 0.35, 1),
				"telegraph_color": Color(0.45, 1.0, 0.38, 1),
				"tentacle_count": 6,
				"eye_radius": 7.0,
			},
			"phases": [
				{
					"phase_number": 1,
					"phase_name": "HIVE AWAKENED",
					"min_max_score": 0,
					"cooldown_scale": 1.0,
					"telegraph_scale": 1.0,
					"duration_scale": 1.0,
				},
				{
					"phase_number": 2,
					"phase_name": "OVERCHARGED CORE",
					"min_max_score": 4,
					"cooldown_scale": 0.85,
					"telegraph_scale": 0.90,
					"duration_scale": 1.05,
				},
			],
			"abilities": [
				{
					"ability_id": "spore_cloud",
					"display_name": "SPORE CLOUD",
					"description": "Releases bio-spores that slow the ball by 28% inside the cloud.",
					"category": BossAbilityData.AbilityCategory.ZONE_TERRAIN,
					"telegraph_duration": 1.4,
					"cast_duration": 0.15,
					"active_duration": 5.5,
					"cooldown_duration": 7.5,
					"min_phase": 1,
					"weight": 1.0,
					"allow_overlap_categories": [],
					"effect_params": {
						"zone_type": "spore_cloud",
						"zone_style": "organic_spores",
						"size": Vector2(104.0, 128.0),
						"placement_mode": BossAbilityData.ZonePlacementMode.PLAYER_HALF,
						"rel_x": 0.34,
						"ball_speed_multiplier": 0.72,
						"paddle_speed_multiplier": 1.0,
						"primary_color": Color(0.24, 0.92, 0.45, 1),
						"secondary_color": Color(0.66, 0.28, 0.96, 1),
						"label": "SPORE CLOUD (-28% BALL)",
					},
					"counter_hint": "AIM WIDE OR RETURN 2x TO DISPERSE",
					"counter_type": "paddle_returns",
					"counter_params": {
						"required_player_returns": 2,
						"fast_return_speed_bonus": 285.0,
					},
					"powerup_interactions": {
						"weakness_powerup_ids": ["energy_ball", "speed_boost"],
						"denial_powerup_ids": [],
						"corruption_map": {},
					},
				},
			],
			"encounter_config": {
				"target_score": 7,
				"preserves_bonus_win_by_two": true,
			},
		},
		VOLTBERUS_ID: {
			"boss_id": VOLTBERUS_ID,
			"display_name": "VOLTBERUS",
			"subtitle": "THREE-HEADED ELECTRIC GUARDIAN",
			"world_id": "world_02",
			"level_id": "w2_l10",
			"initial_ability_delay": 2.5,
			"visual_profile": {
				"style": "voltberus",
				"primary_color": Color(1.0, 0.88, 0.16, 1.0),
				"secondary_color": Color(0.18, 0.92, 1.0, 1.0),
				"steel_color": Color(0.16, 0.21, 0.28, 1.0),
				"spark_color": Color(0.96, 0.99, 1.0, 1.0),
				"telegraph_color": Color(1.0, 0.88, 0.16, 1.0),
			},
			"phases": [
				{
					"phase_number": 1,
					"phase_name": "HIGH VOLTAGE",
					"min_max_score": 0,
					"cooldown_scale": 1.0,
					"telegraph_scale": 1.0,
					"duration_scale": 1.0,
				},
			],
			"abilities": [
				{
					"ability_id": "electric_rail",
					"display_name": "ELECTRIC RAIL",
					"description": "Projects a three-prong high-voltage rail across the arena that doubles ball speed on contact.",
					"category": BossAbilityData.AbilityCategory.BALL_MODIFIER,
					"telegraph_duration": 0.7,
					"cast_duration": 0.12,
					"active_duration": 5.0,
					"cooldown_duration": 10.0,
					"min_phase": 1,
					"weight": 1.0,
					"allow_overlap_categories": [],
					"effect_params": {
						"modifier_type": "electric_rail",
						"activation_mode": "crossing_gate",
						"placement_mode": BossAbilityData.ZonePlacementMode.CUSTOM_REL,
						"rel_x": 0.60,
						"rel_x_options": [0.60, 0.42, 0.68],
						"rail_width": 10.0,
						"height_ratio": 1.0,
						"ball_speed_multiplier": 2.0,
						"effect_duration": 3.5,
						"consume_on_cross": true,
						"primary_color": Color(1.0, 0.88, 0.16, 1.0),
						"secondary_color": Color(0.18, 0.92, 1.0, 1.0),
						"steel_color": Color(0.16, 0.21, 0.28, 1.0),
						"spark_color": Color(0.96, 0.99, 1.0, 1.0),
						"label": "ELECTRIC RAIL · 2x",
					},
					"counter_hint": "FLAT GROUNDED RETURN DISCHARGES RAIL",
					"counter_type": "grounded_return",
					"counter_params": {
						"max_grounded_angle_deg": 12.0,
						"counter_banner_verb": "DISCHARGED",
					},
					"powerup_interactions": {
						"weakness_powerup_ids": [],
						"denial_powerup_ids": [],
						"corruption_map": {},
					},
				},
			],
			"encounter_config": {
				"target_score": 7,
				"deferred_until_stage": "4F-6",
			},
		},
	}


static func build_all() -> Dictionary:
	var out: Dictionary = {}
	var defs := _get_definitions()
	for id_key in defs.keys():
		out[id_key] = BossData.from_dict(defs[id_key] as Dictionary)
	return out


static func get_boss(boss_id: String) -> BossData:
	var defs := _get_definitions()
	if defs.has(boss_id):
		return BossData.from_dict(defs[boss_id] as Dictionary)
	return null


static func get_boss_for_level(level_id: String) -> BossData:
	var defs := _get_definitions()
	for id_key in defs.keys():
		var raw: Dictionary = defs[id_key]
		if str(raw.get("level_id", "")) == level_id:
			return BossData.from_dict(raw)
	return null
