class_name WorldThemeCatalog
extends RefCounted
## Maps PingPongKing world IDs (and Quick Match neutral default) to WorldThemeData
## definitions and resolves level-specific environment configurations safely.

const QUICK_MATCH_THEME_ID: String = "arcade_classic"
const QUICK_MATCH_ENV_ID: String = "arcade_default"
const WORLD_1_THEME_ID: String = "alien_spaceship"

const WORLD_1_ENVIRONMENT_IDS: Array[String] = [
	"w1_docking_bay",
	"w1_cargo_sector",
	"w1_energy_conduits",
	"w1_observation_deck",
	"w1_security_chamber",
	"w1_crew_quarters",
	"w1_research_lab",
	"w1_reactor_core",
	"w1_command_bridge",
	"w1_alien_throne",
]


static func get_quick_match_theme() -> WorldThemeData:
	var theme := WorldThemeData.new()
	theme.theme_id = QUICK_MATCH_THEME_ID
	theme.world_id = ""
	theme.display_name = "Classic Arcade"
	theme.backdrop_color = Color(0.0509804, 0.0666667, 0.121569, 1)
	theme.playfield_color = Color(0.0784314, 0.105882, 0.196078, 1)
	theme.center_line_color = Color(0.164706, 0.219608, 0.341176, 1)
	theme.wall_color = Color(0.219608, 0.741176, 0.972549, 1)
	theme.left_goal_color = Color(0.219608, 0.741176, 0.972549, 0.35)
	theme.right_goal_color = Color(0.984314, 0.443137, 0.521569, 0.35)
	theme.player_paddle_color = Color(0.219608, 0.741176, 0.972549, 1)
	theme.ai_paddle_color = Color(0.984314, 0.443137, 0.521569, 1)
	theme.ball_color = Color(0.980392, 0.8, 0.0823529, 1)
	theme.accent_primary_color = Color(0.219608, 0.741176, 0.972549, 1)
	theme.accent_secondary_color = Color(0.984314, 0.74902, 0.141176, 1)
	theme.environments = {
		QUICK_MATCH_ENV_ID: {
			"id": QUICK_MATCH_ENV_ID,
			"name": "Arcade Court",
			"variant": "none",
			"animated": false,
		},
	}
	return theme


static func get_theme_for_world(world_id: String) -> WorldThemeData:
	if world_id == "world_01":
		return _build_world_1_alien_spaceship_theme()
	if world_id.begins_with("world_"):
		return _build_placeholder_world_theme(world_id)
	return get_quick_match_theme()


static func resolve_presentation(world_id: String, environment_id: String = "") -> Dictionary:
	if world_id.is_empty():
		var qm_theme := get_quick_match_theme()
		return {
			"theme": qm_theme,
			"environment_id": QUICK_MATCH_ENV_ID,
			"environment": qm_theme.get_environment_config(QUICK_MATCH_ENV_ID),
		}

	var theme := get_theme_for_world(world_id)
	var resolved_env_id := environment_id
	if not theme.has_environment(resolved_env_id):
		var env_ids := theme.get_environment_ids()
		resolved_env_id = env_ids[0] if not env_ids.is_empty() else QUICK_MATCH_ENV_ID

	return {
		"theme": theme,
		"environment_id": resolved_env_id,
		"environment": theme.get_environment_config(resolved_env_id),
	}


static func validate_environment_id(world_id: String, environment_id: String) -> bool:
	var theme := get_theme_for_world(world_id)
	return theme.has_environment(environment_id)


static func _build_world_1_alien_spaceship_theme() -> WorldThemeData:
	var theme := WorldThemeData.new()
	theme.theme_id = WORLD_1_THEME_ID
	theme.world_id = "world_01"
	theme.display_name = "Alien Spaceship"
	theme.backdrop_color = Color(0.0313726, 0.0509804, 0.105882, 1)
	theme.playfield_color = Color(0.0588235, 0.0862745, 0.168627, 1)
	theme.center_line_color = Color(0.14902, 0.278431, 0.439216, 1)
	theme.wall_color = Color(0.133333, 0.827451, 0.933333, 1)
	theme.left_goal_color = Color(0.219608, 0.741176, 0.972549, 0.38)
	theme.right_goal_color = Color(0.85098, 0.27451, 0.937255, 0.38)
	theme.player_paddle_color = Color(0.219608, 0.847059, 0.988235, 1)
	theme.ai_paddle_color = Color(0.984314, 0.392157, 0.568627, 1)
	theme.ball_color = Color(0.980392, 0.835294, 0.156863, 1)
	theme.accent_primary_color = Color(0.133333, 0.827451, 0.933333, 1)
	theme.accent_secondary_color = Color(0.658824, 0.333333, 0.968627, 1)
	theme.audio_config = {
		"ambient_profile": "spaceship_hum",
		"paddle_sfx_profile": "plasma_ping",
	}

	theme.environments = {
		"w1_docking_bay": {
			"id": "w1_docking_bay",
			"name": "Docking Bay",
			"variant": "docking_bay",
			"animated": true,
			"backdrop_color": Color(0.0313726, 0.0470588, 0.0980392, 1),
			"playfield_color": Color(0.054902, 0.0862745, 0.164706, 1),
			"wall_color": Color(0.133333, 0.827451, 0.933333, 1),
			"center_line_color": Color(0.180392, 0.329412, 0.494118, 1),
			"accent_primary_color": Color(0.133333, 0.827451, 0.933333, 1),
			"accent_secondary_color": Color(0.384314, 0.517647, 0.72549, 1),
			"hull_color": Color(0.0941176, 0.137255, 0.243137, 1),
		},
		"w1_cargo_sector": {
			"id": "w1_cargo_sector",
			"name": "Cargo Sector",
			"variant": "cargo_sector",
			"animated": true,
			"backdrop_color": Color(0.0431373, 0.054902, 0.0980392, 1),
			"playfield_color": Color(0.0666667, 0.0901961, 0.14902, 1),
			"wall_color": Color(0.219608, 0.741176, 0.972549, 1),
			"center_line_color": Color(0.243137, 0.305882, 0.415686, 1),
			"accent_primary_color": Color(0.960784, 0.619608, 0.0431373, 1),
			"accent_secondary_color": Color(0.133333, 0.827451, 0.933333, 1),
			"hull_color": Color(0.121569, 0.156863, 0.231373, 1),
		},
		"w1_energy_conduits": {
			"id": "w1_energy_conduits",
			"name": "Energy Conduits",
			"variant": "energy_conduits",
			"animated": true,
			"backdrop_color": Color(0.0235294, 0.0509804, 0.117647, 1),
			"playfield_color": Color(0.0431373, 0.0862745, 0.184314, 1),
			"wall_color": Color(0.0235294, 0.713726, 0.831373, 1),
			"center_line_color": Color(0.145098, 0.4, 0.615686, 1),
			"accent_primary_color": Color(0.133333, 0.827451, 0.933333, 1),
			"accent_secondary_color": Color(0.231373, 0.509804, 0.964706, 1),
			"hull_color": Color(0.0705882, 0.133333, 0.270588, 1),
		},
		"w1_observation_deck": {
			"id": "w1_observation_deck",
			"name": "Observation Deck",
			"variant": "observation_deck",
			"animated": true,
			"backdrop_color": Color(0.0156863, 0.0235294, 0.0745098, 1),
			"playfield_color": Color(0.0313726, 0.0509804, 0.12549, 1),
			"wall_color": Color(0.380392, 0.72549, 0.988235, 1),
			"center_line_color": Color(0.231373, 0.258824, 0.486275, 1),
			"accent_primary_color": Color(0.545098, 0.360784, 0.964706, 1),
			"accent_secondary_color": Color(0.133333, 0.827451, 0.933333, 1),
			"hull_color": Color(0.0862745, 0.113725, 0.235294, 1),
		},
		"w1_security_chamber": {
			"id": "w1_security_chamber",
			"name": "Security Chamber",
			"variant": "security_chamber",
			"animated": true,
			"backdrop_color": Color(0.0431373, 0.0470588, 0.0901961, 1),
			"playfield_color": Color(0.0666667, 0.0745098, 0.137255, 1),
			"wall_color": Color(0.219608, 0.741176, 0.972549, 1),
			"right_goal_color": Color(0.937255, 0.266667, 0.266667, 0.42),
			"center_line_color": Color(0.243137, 0.278431, 0.403922, 1),
			"accent_primary_color": Color(0.937255, 0.266667, 0.266667, 1),
			"accent_secondary_color": Color(0.219608, 0.741176, 0.972549, 1),
			"hull_color": Color(0.113725, 0.129412, 0.211765, 1),
		},
		"w1_crew_quarters": {
			"id": "w1_crew_quarters",
			"name": "Crew Quarters",
			"variant": "crew_quarters",
			"animated": true,
			"backdrop_color": Color(0.0392157, 0.0470588, 0.113725, 1),
			"playfield_color": Color(0.0666667, 0.0823529, 0.176471, 1),
			"wall_color": Color(0.388235, 0.4, 0.945098, 1),
			"center_line_color": Color(0.231373, 0.282353, 0.486275, 1),
			"accent_primary_color": Color(0.219608, 0.741176, 0.972549, 1),
			"accent_secondary_color": Color(0.545098, 0.360784, 0.964706, 1),
			"hull_color": Color(0.105882, 0.129412, 0.258824, 1),
		},
		"w1_research_lab": {
			"id": "w1_research_lab",
			"name": "Research Laboratory",
			"variant": "research_lab",
			"animated": true,
			"backdrop_color": Color(0.0235294, 0.0588235, 0.109804, 1),
			"playfield_color": Color(0.0431373, 0.101961, 0.172549, 1),
			"wall_color": Color(0.176471, 0.831373, 0.74902, 1),
			"center_line_color": Color(0.141176, 0.376471, 0.478431, 1),
			"accent_primary_color": Color(0.176471, 0.831373, 0.74902, 1),
			"accent_secondary_color": Color(0.219608, 0.741176, 0.972549, 1),
			"hull_color": Color(0.0705882, 0.156863, 0.243137, 1),
		},
		"w1_reactor_core": {
			"id": "w1_reactor_core",
			"name": "Reactor Core",
			"variant": "reactor_core",
			"animated": true,
			"backdrop_color": Color(0.0352941, 0.027451, 0.105882, 1),
			"playfield_color": Color(0.0627451, 0.054902, 0.168627, 1),
			"wall_color": Color(0.133333, 0.827451, 0.933333, 1),
			"right_goal_color": Color(0.658824, 0.333333, 0.968627, 0.42),
			"center_line_color": Color(0.278431, 0.243137, 0.517647, 1),
			"accent_primary_color": Color(0.133333, 0.827451, 0.933333, 1),
			"accent_secondary_color": Color(0.658824, 0.333333, 0.968627, 1),
			"hull_color": Color(0.109804, 0.0941176, 0.266667, 1),
		},
		"w1_command_bridge": {
			"id": "w1_command_bridge",
			"name": "Command Bridge",
			"variant": "command_bridge",
			"animated": true,
			"backdrop_color": Color(0.0235294, 0.0352941, 0.0941176, 1),
			"playfield_color": Color(0.0470588, 0.0705882, 0.160784, 1),
			"wall_color": Color(0.219608, 0.741176, 0.972549, 1),
			"center_line_color": Color(0.227451, 0.32549, 0.533333, 1),
			"accent_primary_color": Color(0.219608, 0.741176, 0.972549, 1),
			"accent_secondary_color": Color(0.960784, 0.619608, 0.0431373, 1),
			"hull_color": Color(0.0862745, 0.129412, 0.262745, 1),
		},
		"w1_alien_throne": {
			"id": "w1_alien_throne",
			"name": "Alien Throne / Ship Core",
			"variant": "alien_throne",
			"animated": true,
			"is_boss": true,
			"backdrop_color": Color(0.0352941, 0.0156863, 0.0862745, 1),
			"playfield_color": Color(0.0705882, 0.0352941, 0.145098, 1),
			"wall_color": Color(0.85098, 0.27451, 0.937255, 1),
			"left_goal_color": Color(0.133333, 0.827451, 0.933333, 0.45),
			"right_goal_color": Color(0.85098, 0.27451, 0.937255, 0.5),
			"center_line_color": Color(0.415686, 0.196078, 0.580392, 1),
			"ai_paddle_color": Color(0.92549, 0.282353, 0.6, 1),
			"accent_primary_color": Color(0.85098, 0.27451, 0.937255, 1),
			"accent_secondary_color": Color(0.133333, 0.827451, 0.933333, 1),
			"hull_color": Color(0.137255, 0.0705882, 0.258824, 1),
		},
	}
	return theme


static func _build_placeholder_world_theme(world_id: String) -> WorldThemeData:
	var theme := get_quick_match_theme()
	theme.theme_id = "placeholder_%s" % world_id
	theme.world_id = world_id
	theme.display_name = "Placeholder Theme (%s)" % world_id
	return theme
