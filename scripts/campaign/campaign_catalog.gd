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
		"ball_starting_speed": 200.0,
		"ball_speed_increment": 11.0,
		"objective": "Clear the outer hangar against DOCKING DRONE (First to 5).",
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
		"ball_starting_speed": 208.0,
		"ball_speed_increment": 12.0,
		"objective": "Outlast CARGO SENTINEL in the freight bay (First to 5).",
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
		"ball_starting_speed": 214.0,
		"ball_speed_increment": 12.5,
		"objective": "Defeat ENERGY SCOUT along the plasma pipes (First to 5).",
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
		"ball_starting_speed": 220.0,
		"ball_speed_increment": 13.0,
		"objective": "Beat OBSERVER UNIT beneath the starfield glass (First to 5).",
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
		"ball_starting_speed": 226.0,
		"ball_speed_increment": 13.5,
		"objective": "Breach the defense grid vs SECURITY PROXY (First to 5).",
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
		"ball_starting_speed": 232.0,
		"ball_speed_increment": 14.0,
		"objective": "Defeat QUARTERS DEFENDER in the upper habitats (First to 5).",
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
		"ball_starting_speed": 238.0,
		"ball_speed_increment": 14.5,
		"objective": "Overcome LAB EXPERIMENT inside the cryo lab (First to 5).",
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
		"ball_starting_speed": 244.0,
		"ball_speed_increment": 15.0,
		"objective": "Defeat REACTOR GUARDIAN over the plasma core (First to 5).",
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
		"ball_starting_speed": 250.0,
		"ball_speed_increment": 15.5,
		"objective": "Outplay COMMAND EXECUTOR on the starship bridge (First to 5).",
	},
	{
		"name": "Alien Throne / Ship Core",
		"opponent": "THE XENO OVERLORD",
		"environment_id": "w1_alien_throne",
		"difficulty": 6,
		"target_score": 7,
		"ai_max_speed": 256.0,
		"ai_reaction_smoothing": 12.0,
		"ai_dead_zone": 6.5,
		"ball_starting_speed": 256.0,
		"ball_speed_increment": 16.0,
		"objective": "Defeat World 1 Guardian THE XENO OVERLORD (First to 7).",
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
			"ball_starting_speed": float(w1_spec["ball_starting_speed"]),
			"ball_speed_increment": float(w1_spec["ball_speed_increment"]),
		}
		level.objective_config = {
			"description": str(w1_spec["objective"]),
			"target_score": level.target_score,
		}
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
			"ball_starting_speed": clampf(205.0 + float(level_number - 1) * 4.0 + float(world_order - 1) * 6.0, 205.0, 275.0),
			"ball_speed_increment": clampf(12.0 + float(global_step) * 0.08, 12.0, 20.0),
		}
		var obj_desc := "Win the match (First to %d)" % level.target_score
		if level_number == LEVELS_PER_WORLD:
			obj_desc = "Defeat the World %d Guardian (First to %d)" % [world_order, level.target_score]
		level.objective_config = {
			"description": obj_desc,
			"target_score": level.target_score,
		}

	var reqs: Array[String] = []
	if level_number > 1:
		reqs.append(format_level_id(world_order, level_number - 1))
	elif world_order > 1:
		reqs.append(format_level_id(world_order - 1, LEVELS_PER_WORLD))
	level.required_level_ids = reqs

	return level
