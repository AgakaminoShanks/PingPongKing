class_name CampaignCatalog
extends RefCounted
## Structured definition catalog for all 10 PingPongKing worlds and 100 level slots.
## World 1 is the complete Alien Spaceship campaign (10 playable levels with
## distinct environments, opponents, and progressive difficulty).
## Worlds 2-10 preserve stable IDs and placeholder metadata for later stages.

const TOTAL_WORLDS: int = 10
const LEVELS_PER_WORLD: int = 10

const WORLD_SPECS: Array[Dictionary] = [
	{
		"id": "world_01",
		"name": "Alien Spaceship",
		"description": "Board an interstellar craft and duel across ten high-tech decks.",
		"theme_id": "alien_spaceship",
		"placeholder": false,
	},
	{
		"id": "world_02",
		"name": "Tropical Splash",
		"description": "[Placeholder] Sunlit beachside rallies and breezy returns.",
		"theme_id": "placeholder_world_02",
		"placeholder": true,
	},
	{
		"id": "world_03",
		"name": "Yeti's Frozen Peak",
		"description": "[Placeholder] Crisp alpine arena overlooking icy cliffs.",
		"theme_id": "placeholder_world_03",
		"placeholder": true,
	},
	{
		"id": "world_04",
		"name": "Neon City",
		"description": "[Placeholder] High-speed cyber court under midnight lights.",
		"theme_id": "placeholder_world_04",
		"placeholder": true,
	},
	{
		"id": "world_05",
		"name": "Wildwood",
		"description": "[Placeholder] Ancient jungle canopy match grounds.",
		"theme_id": "placeholder_world_05",
		"placeholder": true,
	},
	{
		"id": "world_06",
		"name": "Sunscorched Kingdom",
		"description": "[Placeholder] Golden dunes and sandstone temple walls.",
		"theme_id": "placeholder_world_06",
		"placeholder": true,
	},
	{
		"id": "world_07",
		"name": "Cosmic Clash",
		"description": "[Placeholder] Starlight orbital platform arena.",
		"theme_id": "placeholder_world_07",
		"placeholder": true,
	},
	{
		"id": "world_08",
		"name": "Sugar Rush",
		"description": "[Placeholder] Bright candy arcade stadium.",
		"theme_id": "placeholder_world_08",
		"placeholder": true,
	},
	{
		"id": "world_09",
		"name": "Inferno",
		"description": "[Placeholder] Volcanic caldera championship court.",
		"theme_id": "placeholder_world_09",
		"placeholder": true,
	},
	{
		"id": "world_10",
		"name": "King's Arena",
		"description": "[Placeholder] Grand finale throne room for the Pong crown.",
		"theme_id": "placeholder_world_10",
		"placeholder": true,
	},
]

const WORLD_1_SPECS: Array[Dictionary] = [
	{
		"name": "Docking Bay",
		"opponent": "DOCKING DRONE",
		"environment_id": "w1_docking_bay",
		"difficulty": 1,
		"target_score": 5,
		"ai_max_speed": 160.0,
		"ai_reaction_smoothing": 6.5,
		"ai_dead_zone": 14.0,
		"ai_reaction_delay": 0.14,
		"ai_prediction_accuracy": 0.05,
		"ai_mistake_probability": 0.16,
		"ball_starting_speed": 200.0,
		"ball_speed_increment": 11.0,
		"objective_type": 0,
		"objective_title": "STANDARD VICTORY",
		"objective": "Win the match (First to 5).",
		"powerup_config": {"enabled": false},
	},
	{
		"name": "Cargo Sector",
		"opponent": "CARGO SENTINEL",
		"environment_id": "w1_cargo_sector",
		"difficulty": 1,
		"target_score": 5,
		"ai_max_speed": 172.0,
		"ai_reaction_smoothing": 7.0,
		"ai_dead_zone": 13.0,
		"ai_reaction_delay": 0.11,
		"ai_prediction_accuracy": 0.12,
		"ai_mistake_probability": 0.12,
		"ball_starting_speed": 208.0,
		"ball_speed_increment": 12.0,
		"objective_type": 1,
		"objective_title": "CLEAN VICTORY",
		"objective": "Win First to 5, AI <= 3 pts.",
		"max_opponent_score": 3,
		"powerup_config": {"enabled": false},
	},
	{
		"name": "Energy Conduits",
		"opponent": "ENERGY SCOUT",
		"environment_id": "w1_energy_conduits",
		"difficulty": 2,
		"target_score": 5,
		"ai_max_speed": 184.0,
		"ai_reaction_smoothing": 7.6,
		"ai_dead_zone": 12.0,
		"ai_reaction_delay": 0.09,
		"ai_prediction_accuracy": 0.18,
		"ai_mistake_probability": 0.10,
		"ball_starting_speed": 214.0,
		"ball_speed_increment": 12.5,
		"objective_type": 2,
		"objective_title": "TIMED VICTORY",
		"objective": "Win First to 5 within 75s.",
		"time_limit_seconds": 75.0,
		"powerup_config": {
			"enabled": true,
			"spawn_probability": 0.45,
			"spawn_cooldown": 7.5,
			"max_simultaneous_pickups": 1,
			"allowed_types": ["paddle_expansion", "paddle_boost", "speed_boost", "energy_ball"],
		},
	},
	{
		"name": "Observation Deck",
		"opponent": "OBSERVER UNIT",
		"environment_id": "w1_observation_deck",
		"difficulty": 2,
		"target_score": 5,
		"ai_max_speed": 194.0,
		"ai_reaction_smoothing": 8.2,
		"ai_dead_zone": 11.0,
		"ai_reaction_delay": 0.07,
		"ai_prediction_accuracy": 0.24,
		"ai_mistake_probability": 0.08,
		"ball_starting_speed": 220.0,
		"ball_speed_increment": 13.0,
		"objective_type": 3,
		"objective_title": "COMEBACK VICTORY",
		"objective": "Win after AI reaches 2+ pts.",
		"min_opponent_score_reached": 2,
		"powerup_config": {"enabled": false},
	},
	{
		"name": "Security Chamber",
		"opponent": "SECURITY PROXY",
		"environment_id": "w1_security_chamber",
		"difficulty": 3,
		"target_score": 5,
		"ai_max_speed": 204.0,
		"ai_reaction_smoothing": 8.8,
		"ai_dead_zone": 10.0,
		"ai_reaction_delay": 0.05,
		"ai_prediction_accuracy": 0.30,
		"ai_mistake_probability": 0.06,
		"ball_starting_speed": 226.0,
		"ball_speed_increment": 13.5,
		"objective_type": 1,
		"objective_title": "CLEAN VICTORY",
		"objective": "Win First to 5, AI <= 2 pts.",
		"max_opponent_score": 2,
		"powerup_config": {
			"enabled": true,
			"spawn_probability": 0.40,
			"spawn_cooldown": 8.5,
			"max_simultaneous_pickups": 1,
			"allowed_types": ["paddle_expansion", "energy_shield", "slow_ball"],
		},
	},
	{
		"name": "Crew Quarters",
		"opponent": "QUARTERS DEFENDER",
		"environment_id": "w1_crew_quarters",
		"difficulty": 3,
		"target_score": 5,
		"ai_max_speed": 214.0,
		"ai_reaction_smoothing": 9.4,
		"ai_dead_zone": 9.5,
		"ai_reaction_delay": 0.04,
		"ai_prediction_accuracy": 0.36,
		"ai_mistake_probability": 0.05,
		"ball_starting_speed": 232.0,
		"ball_speed_increment": 14.0,
		"objective_type": 0,
		"objective_title": "STANDARD VICTORY",
		"objective": "Win the duel (First to 5).",
		"powerup_config": {
			"enabled": true,
			"spawn_probability": 0.50,
			"spawn_cooldown": 7.0,
			"max_simultaneous_pickups": 1,
			"allowed_types": [],
		},
	},
	{
		"name": "Research Laboratory",
		"opponent": "LAB EXPERIMENT",
		"environment_id": "w1_research_lab",
		"difficulty": 4,
		"target_score": 5,
		"ai_max_speed": 224.0,
		"ai_reaction_smoothing": 10.0,
		"ai_dead_zone": 8.5,
		"ai_reaction_delay": 0.03,
		"ai_prediction_accuracy": 0.44,
		"ai_mistake_probability": 0.04,
		"ball_starting_speed": 238.0,
		"ball_speed_increment": 14.5,
		"objective_type": 4,
		"objective_title": "PERFORMANCE VICTORY",
		"objective": "Win First to 5 by 2+ pts.",
		"min_margin": 2,
		"powerup_config": {
			"enabled": true,
			"spawn_probability": 0.65,
			"spawn_cooldown": 6.0,
			"max_simultaneous_pickups": 2,
			"allowed_types": [],
		},
	},
	{
		"name": "Reactor Core",
		"opponent": "REACTOR GUARDIAN",
		"environment_id": "w1_reactor_core",
		"difficulty": 4,
		"target_score": 5,
		"ai_max_speed": 234.0,
		"ai_reaction_smoothing": 10.6,
		"ai_dead_zone": 8.0,
		"ai_reaction_delay": 0.02,
		"ai_prediction_accuracy": 0.52,
		"ai_mistake_probability": 0.03,
		"ball_starting_speed": 244.0,
		"ball_speed_increment": 15.0,
		"objective_type": 2,
		"objective_title": "TIMED VICTORY",
		"objective": "Win First to 5 within 60s.",
		"time_limit_seconds": 60.0,
		"powerup_config": {
			"enabled": true,
			"spawn_probability": 0.60,
			"spawn_cooldown": 6.5,
			"max_simultaneous_pickups": 2,
			"allowed_types": ["paddle_boost", "speed_boost", "energy_ball", "paddle_reduction"],
		},
	},
	{
		"name": "Command Bridge",
		"opponent": "COMMAND EXECUTOR",
		"environment_id": "w1_command_bridge",
		"difficulty": 5,
		"target_score": 5,
		"ai_max_speed": 244.0,
		"ai_reaction_smoothing": 11.2,
		"ai_dead_zone": 7.0,
		"ai_reaction_delay": 0.01,
		"ai_prediction_accuracy": 0.60,
		"ai_mistake_probability": 0.02,
		"ball_starting_speed": 250.0,
		"ball_speed_increment": 15.5,
		"objective_type": 4,
		"objective_title": "PERFORMANCE VICTORY",
		"objective": "Win by 2+ pts within 65s.",
		"min_margin": 2,
		"time_limit_seconds": 65.0,
		"powerup_config": {
			"enabled": true,
			"spawn_probability": 0.50,
			"spawn_cooldown": 7.5,
			"max_simultaneous_pickups": 1,
			"allowed_types": [],
		},
	},
	{
		"name": "Alien Throne / Ship Core",
		"opponent": "THE XENO OVERLORD",
		"boss_id": "xeno_orb",
		"environment_id": "w1_alien_throne",
		"difficulty": 6,
		"target_score": 7,
		"ai_max_speed": 256.0,
		"ai_reaction_smoothing": 12.0,
		"ai_dead_zone": 6.5,
		"ai_reaction_delay": 0.0,
		"ai_prediction_accuracy": 0.0,
		"ai_mistake_probability": 0.0,
		"ball_starting_speed": 256.0,
		"ball_speed_increment": 16.0,
		"objective_type": 0,
		"objective_title": "BOSS DUEL",
		"objective": "Defeat THE XENO OVERLORD (First to 7).",
		"bonus_objective": {
			"enabled": true,
			"min_margin": 2,
			"description": "Win by 2+ pts",
		},
		"powerup_config": {"enabled": false, "spawn_probability": 0.0, "allowed_types": []},
	},
]


static func build_all_worlds() -> Array[CampaignWorldData]:
	var worlds: Array[CampaignWorldData] = []
	for w_idx in range(WORLD_SPECS.size()):
		var spec: Dictionary = WORLD_SPECS[w_idx]
		var world_order: int = w_idx + 1
		var world_id: String = str(spec["id"])
		var is_world_placeholder: bool = bool(spec["placeholder"])

		var world := CampaignWorldData.new()
		world.world_id = world_id
		world.world_name = str(spec["name"])
		world.world_description = str(spec["description"])
		world.world_order = world_order
		world.theme_id = str(spec.get("theme_id", "placeholder_%s" % world_id))
		world.is_placeholder = is_world_placeholder

		if world_order > 1:
			var prev_order: int = world_order - 1
			world.required_world_id = "world_%02d" % prev_order
			world.required_level_id = format_level_id(prev_order, LEVELS_PER_WORLD)

		var world_levels: Array[CampaignLevelData] = []
		for level_num in range(1, LEVELS_PER_WORLD + 1):
			var level := _build_level(world_order, world_id, level_num, is_world_placeholder)
			world_levels.append(level)
		world.levels = world_levels
		worlds.append(world)

	return worlds


static func format_level_id(world_order: int, level_number: int) -> String:
	return "w%d_l%02d" % [world_order, level_number]


static func _build_level(
	world_order: int,
	world_id: String,
	level_number: int,
	is_world_placeholder: bool
) -> CampaignLevelData:
	var level := CampaignLevelData.new()
	level.level_id = format_level_id(world_order, level_number)
	level.world_id = world_id
	level.world_order = world_order
	level.level_number = level_number
	level.is_placeholder = is_world_placeholder
	level.objective_type = CampaignLevelData.ObjectiveType.WIN_MATCH

	if world_order == 1:
		var w1_spec: Dictionary = WORLD_1_SPECS[level_number - 1]
		level.level_name = str(w1_spec["name"])
		level.difficulty = int(w1_spec["difficulty"])
		level.target_score = int(w1_spec["target_score"])
		level.environment_id = str(w1_spec["environment_id"])
		level.opponent_config = {
			"name": str(w1_spec["opponent"]),
			"ai_max_speed": float(w1_spec["ai_max_speed"]),
			"ai_reaction_smoothing": float(w1_spec["ai_reaction_smoothing"]),
			"ai_dead_zone": float(w1_spec["ai_dead_zone"]),
			"ai_reaction_delay": float(w1_spec.get("ai_reaction_delay", 0.0)),
			"ai_prediction_accuracy": float(w1_spec.get("ai_prediction_accuracy", 0.0)),
			"ai_mistake_probability": float(w1_spec.get("ai_mistake_probability", 0.0)),
			"ball_starting_speed": float(w1_spec["ball_starting_speed"]),
			"ball_speed_increment": float(w1_spec["ball_speed_increment"]),
		}
		var raw_obj_type := int(w1_spec.get("objective_type", 0))
		level.objective_type = _map_objective_int_to_level_enum(raw_obj_type)
		var obj_dict := {
			"objective_id": "%s_obj" % level.level_id,
			"objective_type": raw_obj_type,
			"display_name": str(w1_spec.get("objective_title", "STANDARD VICTORY")),
			"description": str(w1_spec["objective"]),
			"target_score": level.target_score,
			"max_opponent_score": int(w1_spec.get("max_opponent_score", -1)),
			"time_limit_seconds": float(w1_spec.get("time_limit_seconds", 0.0)),
			"min_opponent_score_reached": int(w1_spec.get("min_opponent_score_reached", 0)),
			"min_margin": int(w1_spec.get("min_margin", 0)),
			"bonus_objective": (w1_spec.get("bonus_objective", {}) as Dictionary).duplicate(true),
		}
		level.objective_data = CampaignObjectiveData.from_dict(obj_dict, level.target_score)
		level.objective_config = obj_dict
		level.powerup_config = (w1_spec.get("powerup_config", {"enabled": false}) as Dictionary).duplicate(true)
		level.boss_id = str(w1_spec.get("boss_id", ""))
	else:
		var global_step: int = (world_order - 1) * LEVELS_PER_WORLD + level_number
		level.difficulty = clampi(world_order + int((level_number - 1) / 3), 1, 10)
		level.target_score = 5
		level.level_name = "Stage %d-%d (Placeholder)" % [world_order, level_number]
		level.environment_id = "placeholder_%s" % level.level_id
		level.opponent_config = {
			"name": "W%d BOT %02d" % [world_order, level_number],
			"ai_max_speed": clampf(165.0 + float(level_number - 1) * 7.5 + float(world_order - 1) * 10.0, 165.0, 290.0),
			"ai_reaction_smoothing": clampf(6.5 + float(level_number - 1) * 0.5 + float(world_order - 1) * 0.4, 6.5, 13.0),
			"ai_dead_zone": clampf(14.0 - float(level_number - 1) * 0.6 - float(world_order - 1) * 0.4, 5.0, 14.0),
			"ai_reaction_delay": 0.0,
			"ai_prediction_accuracy": clampf(0.15 + float(world_order - 1) * 0.05, 0.0, 0.75),
			"ai_mistake_probability": 0.0,
			"ball_starting_speed": clampf(205.0 + float(level_number - 1) * 4.0 + float(world_order - 1) * 6.0, 205.0, 275.0),
			"ball_speed_increment": clampf(12.0 + float(global_step) * 0.08, 12.0, 20.0),
		}
		var obj_desc := "Win the match (First to %d)" % level.target_score
		if level_number == LEVELS_PER_WORLD:
			obj_desc = "Defeat the World %d Guardian (First to %d)" % [world_order, level.target_score]
		var ph_obj_dict := {
			"objective_id": "%s_obj" % level.level_id,
			"objective_type": CampaignObjectiveData.ObjectiveType.STANDARD_VICTORY,
			"display_name": "STANDARD VICTORY",
			"description": obj_desc,
			"target_score": level.target_score,
		}
		level.objective_data = CampaignObjectiveData.from_dict(ph_obj_dict, level.target_score)
		level.objective_config = ph_obj_dict
		level.powerup_config = {"enabled": false}

	var reqs: Array[String] = []
	if level_number > 1:
		reqs.append(format_level_id(world_order, level_number - 1))
	elif world_order > 1:
		reqs.append(format_level_id(world_order - 1, LEVELS_PER_WORLD))
	level.required_level_ids = reqs

	return level


static func _map_objective_int_to_level_enum(obj_int: int) -> CampaignLevelData.ObjectiveType:
	match obj_int:
		1:
			return CampaignLevelData.ObjectiveType.WIN_WITH_SCORE_CAP
		2:
			return CampaignLevelData.ObjectiveType.WIN_QUICKLY
		3:
			return CampaignLevelData.ObjectiveType.COMEBACK_VICTORY
		4:
			return CampaignLevelData.ObjectiveType.PERFORMANCE_VICTORY
		99:
			return CampaignLevelData.ObjectiveType.RESERVED_UNSUPPORTED
		_:
			return CampaignLevelData.ObjectiveType.WIN_MATCH

