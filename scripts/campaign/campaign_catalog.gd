class_name CampaignCatalog
extends RefCounted
## Structured definition catalog for all 10 PingPongKing worlds and 100 level slots.
## World 1 uses tuned starter encounters; Worlds 2-10 provide placeholder metadata
## and safe progressive defaults ready for later content stages.

const TOTAL_WORLDS: int = 10
const LEVELS_PER_WORLD: int = 10

const WORLD_SPECS: Array[Dictionary] = [
	{
		"id": "world_01",
		"name": "Haunted Hollow",
		"description": "Candlelit arcade courts for your opening campaign.",
		"placeholder": false,
	},
	{
		"id": "world_02",
		"name": "Tropical Splash",
		"description": "[Placeholder] Sunlit beachside rallies and breezy returns.",
		"placeholder": true,
	},
	{
		"id": "world_03",
		"name": "Yeti's Frozen Peak",
		"description": "[Placeholder] Crisp alpine arena overlooking icy cliffs.",
		"placeholder": true,
	},
	{
		"id": "world_04",
		"name": "Neon City",
		"description": "[Placeholder] High-speed cyber court under midnight lights.",
		"placeholder": true,
	},
	{
		"id": "world_05",
		"name": "Wildwood",
		"description": "[Placeholder] Ancient jungle canopy match grounds.",
		"placeholder": true,
	},
	{
		"id": "world_06",
		"name": "Sunscorched Kingdom",
		"description": "[Placeholder] Golden dunes and sandstone temple walls.",
		"placeholder": true,
	},
	{
		"id": "world_07",
		"name": "Cosmic Clash",
		"description": "[Placeholder] Starlight orbital platform arena.",
		"placeholder": true,
	},
	{
		"id": "world_08",
		"name": "Sugar Rush",
		"description": "[Placeholder] Bright candy arcade stadium.",
		"placeholder": true,
	},
	{
		"id": "world_09",
		"name": "Inferno",
		"description": "[Placeholder] Volcanic caldera championship court.",
		"placeholder": true,
	},
	{
		"id": "world_10",
		"name": "King's Arena",
		"description": "[Placeholder] Grand finale throne room for the Pong crown.",
		"placeholder": true,
	},
]

const WORLD_1_LEVEL_NAMES: Array[String] = [
	"Candle Warmup",
	"Cobweb Rally",
	"Lantern Volley",
	"Graveyard Bounce",
	"Bat Wing Dash",
	"Crypt Guard",
	"Mist Spinner",
	"Gargoyle Wall",
	"Phantom Ace",
	"Hollow Champion",
]

const WORLD_1_OPPONENTS: Array[String] = [
	"PUMPKIN ROOKIE",
	"COBWEB BOT",
	"LANTERN KEEPER",
	"BONE PADDLER",
	"WING SCOUT",
	"CRYPT SENTRY",
	"MIST ACOLYTE",
	"GARGOYLE GUARD",
	"PHANTOM ACE",
	"HOLLOW KING",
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

	var global_step: int = (world_order - 1) * LEVELS_PER_WORLD + level_number
	level.difficulty = clampi(world_order + int((level_number - 1) / 3), 1, 10)
	level.target_score = 5
	level.objective_type = CampaignLevelData.ObjectiveType.WIN_MATCH

	if world_order == 1:
		level.level_name = WORLD_1_LEVEL_NAMES[level_number - 1]
	else:
		level.level_name = "Stage %d-%d (Placeholder)" % [world_order, level_number]

	var opp_name: String = (
		WORLD_1_OPPONENTS[level_number - 1]
		if world_order == 1
		else "W%d BOT %02d" % [world_order, level_number]
	)

	var ai_speed: float = clampf(165.0 + float(level_number - 1) * 7.5 + float(world_order - 1) * 10.0, 165.0, 290.0)
	var ai_smoothing: float = clampf(6.5 + float(level_number - 1) * 0.5 + float(world_order - 1) * 0.4, 6.5, 13.0)
	var ai_dead_zone: float = clampf(14.0 - float(level_number - 1) * 0.6 - float(world_order - 1) * 0.4, 5.0, 14.0)
	var ball_start_speed: float = clampf(205.0 + float(level_number - 1) * 4.0 + float(world_order - 1) * 6.0, 205.0, 275.0)
	var ball_increment: float = clampf(12.0 + float(global_step) * 0.08, 12.0, 20.0)

	level.opponent_config = {
		"name": opp_name,
		"ai_max_speed": ai_speed,
		"ai_reaction_smoothing": ai_smoothing,
		"ai_dead_zone": ai_dead_zone,
		"ball_starting_speed": ball_start_speed,
		"ball_speed_increment": ball_increment,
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
