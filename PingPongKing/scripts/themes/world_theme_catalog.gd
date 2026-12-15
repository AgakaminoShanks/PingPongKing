class_name WorldThemeCatalog
extends RefCounted
## Maps PingPongKing world IDs (and Quick Match neutral default) to WorldThemeData
## definitions and resolves level-specific presentation configurations safely.
## Stage 4C defines World 1's ten environments entirely through data profiles:
## background, lighting, animation, particles, decorations, and boss_presentation.

const QUICK_MATCH_THEME_ID: String = "arcade_classic"
const QUICK_MATCH_ENV_ID: String = "arcade_default"
const WORLD_1_THEME_ID: String = "alien_spaceship"
const WORLD_2_THEME_ID: String = "the_power_plant"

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

const WORLD_2_ENVIRONMENT_IDS: Array[String] = [
	"w2_cold_start",
	"w2_live_wire",
	"w2_power_surge",
	"w2_conduit_break",
	"w2_static_cling",
	"w2_overload",
	"w2_brownout",
	"w2_arc_jump",
	"w2_grid_failure",
	"w2_voltberus_chamber",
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
			"background": {"mode": "none", "show_hull_apron": false},
			"lighting": {"enabled": false, "ambient_alpha": 0.0, "edge_rim_alpha": 0.0, "sources": []},
			"animation": {"enabled": false, "update_interval": 0.1, "speed_scale": 1.0},
			"particles": {"enabled": false, "count": 0},
			"decorations": [],
			"boss_presentation": {"enabled": false},
		},
	}
	return theme


static func get_theme_for_world(world_id: String) -> WorldThemeData:
	if world_id == "world_01":
		return _build_world_1_alien_spaceship_theme()
	if world_id == "world_02":
		return _build_world_2_power_plant_theme()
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

	var cyan := Color(0.133333, 0.827451, 0.933333, 1)
	var electric := Color(0.231373, 0.509804, 0.964706, 1)
	var amber := Color(0.960784, 0.619608, 0.0431373, 1)
	var violet := Color(0.545098, 0.360784, 0.964706, 1)
	var magenta := Color(0.85098, 0.27451, 0.937255, 1)
	var alert_red := Color(0.937255, 0.266667, 0.266667, 1)
	var mint := Color(0.176471, 0.831373, 0.74902, 1)

	theme.environments = {
		"w1_docking_bay": {
			"id": "w1_docking_bay",
			"name": "Docking Bay",
			"variant": "docking_bay",
			"animated": true,
			"backdrop_color": Color(0.0313726, 0.0470588, 0.0980392, 1),
			"playfield_color": Color(0.054902, 0.0862745, 0.164706, 1),
			"wall_color": cyan,
			"center_line_color": Color(0.180392, 0.329412, 0.494118, 1),
			"accent_primary_color": cyan,
			"accent_secondary_color": Color(0.384314, 0.517647, 0.72549, 1),
			"hull_color": Color(0.0941176, 0.137255, 0.243137, 1),
			"background": {"mode": "industrial_bay", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": cyan,
				"ambient_alpha": 0.06,
				"edge_rim_alpha": 0.14,
				"pulse_speed": 1.8,
				"sources": [
					{"rel_pos": Vector2(0.5, 0.18), "radius": 78.0, "color": cyan, "intensity": 0.18, "pulse_amp": 0.2},
					{"rel_pos": Vector2(0.5, 0.82), "radius": 78.0, "color": cyan, "intensity": 0.18, "pulse_amp": 0.2, "phase": 1.5},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 1.0},
			"particles": {
				"enabled": true,
				"style": "dust",
				"count": 14,
				"speed_min": 8.0,
				"speed_max": 20.0,
				"direction": Vector2(1.0, 0.15),
				"spread_deg": 20.0,
				"lifetime_min": 2.4,
				"lifetime_max": 4.2,
				"opacity_min": 0.16,
				"opacity_max": 0.36,
				"size_min": 1.5,
				"size_max": 2.8,
				"color_primary": cyan,
				"color_secondary": Color(0.68, 0.86, 1.0, 1),
				"spawn_area": "full",
				"behavior": "drift",
			},
			"decorations": [
				{"type": "starfield_windows", "layout": "hangar"},
				{"type": "landing_runway"},
				{"type": "docking_clamps"},
			],
			"boss_presentation": {"enabled": false},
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
			"accent_primary_color": amber,
			"accent_secondary_color": cyan,
			"hull_color": Color(0.121569, 0.156863, 0.231373, 1),
			"background": {"mode": "industrial_bay", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": amber,
				"ambient_alpha": 0.07,
				"edge_rim_alpha": 0.14,
				"pulse_speed": 1.6,
				"sources": [
					{"rel_pos": Vector2(0.22, 0.12), "radius": 62.0, "color": amber, "intensity": 0.17, "pulse_amp": 0.25},
					{"rel_pos": Vector2(0.78, 0.88), "radius": 62.0, "color": amber, "intensity": 0.17, "pulse_amp": 0.25, "phase": 1.4},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 1.0},
			"particles": {
				"enabled": true,
				"style": "sparks",
				"count": 16,
				"speed_min": 14.0,
				"speed_max": 34.0,
				"direction": Vector2(0.0, 1.0),
				"spread_deg": 45.0,
				"lifetime_min": 1.2,
				"lifetime_max": 2.4,
				"opacity_min": 0.22,
				"opacity_max": 0.48,
				"size_min": 1.5,
				"size_max": 3.0,
				"color_primary": amber,
				"color_secondary": cyan,
				"spawn_area": "edges",
				"behavior": "drift",
			},
			"decorations": [
				{"type": "cargo_grating"},
				{"type": "cargo_stacks"},
			],
			"boss_presentation": {"enabled": false},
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
			"accent_primary_color": cyan,
			"accent_secondary_color": electric,
			"hull_color": Color(0.0705882, 0.133333, 0.270588, 1),
			"background": {"mode": "energy_nexus", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": cyan,
				"ambient_alpha": 0.09,
				"edge_rim_alpha": 0.18,
				"pulse_speed": 2.6,
				"sources": [
					{"rel_pos": Vector2(0.24, 0.34), "radius": 68.0, "color": cyan, "intensity": 0.22, "pulse_amp": 0.3},
					{"rel_pos": Vector2(0.76, 0.66), "radius": 68.0, "color": electric, "intensity": 0.22, "pulse_amp": 0.3, "phase": 1.2},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 1.15},
			"particles": {
				"enabled": true,
				"style": "energy",
				"count": 22,
				"speed_min": 28.0,
				"speed_max": 60.0,
				"direction": Vector2(1.0, 0.0),
				"spread_deg": 12.0,
				"lifetime_min": 1.4,
				"lifetime_max": 2.6,
				"opacity_min": 0.24,
				"opacity_max": 0.56,
				"size_min": 2.0,
				"size_max": 3.8,
				"color_primary": cyan,
				"color_secondary": electric,
				"spawn_area": "conduits",
				"behavior": "stream",
			},
			"decorations": [
				{"type": "energy_conduits"},
			],
			"boss_presentation": {"enabled": false},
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
			"accent_primary_color": violet,
			"accent_secondary_color": cyan,
			"hull_color": Color(0.0862745, 0.113725, 0.235294, 1),
			"background": {"mode": "deep_space", "star_count": 34, "nebula_opacity": 0.11, "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": violet,
				"ambient_alpha": 0.07,
				"edge_rim_alpha": 0.13,
				"pulse_speed": 1.4,
				"sources": [
					{"rel_pos": Vector2(0.72, 0.26), "radius": 84.0, "color": cyan, "intensity": 0.16, "pulse_amp": 0.15},
					{"rel_pos": Vector2(0.30, 0.72), "radius": 88.0, "color": violet, "intensity": 0.16, "pulse_amp": 0.2, "phase": 1.0},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 0.9},
			"particles": {
				"enabled": true,
				"style": "stars",
				"count": 18,
				"speed_min": 4.0,
				"speed_max": 12.0,
				"direction": Vector2(-1.0, 0.25),
				"spread_deg": 20.0,
				"lifetime_min": 3.0,
				"lifetime_max": 5.5,
				"opacity_min": 0.20,
				"opacity_max": 0.55,
				"size_min": 1.5,
				"size_max": 3.0,
				"color_primary": cyan,
				"color_secondary": violet,
				"spawn_area": "full",
				"behavior": "drift",
			},
			"decorations": [
				{"type": "cosmic_horizon"},
			],
			"boss_presentation": {"enabled": false},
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
			"accent_primary_color": alert_red,
			"accent_secondary_color": Color(0.219608, 0.741176, 0.972549, 1),
			"hull_color": Color(0.113725, 0.129412, 0.211765, 1),
			"background": {"mode": "industrial_bay", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": alert_red,
				"ambient_alpha": 0.06,
				"edge_rim_alpha": 0.16,
				"pulse_speed": 3.0,
				"sources": [
					{"rel_pos": Vector2(0.14, 0.10), "radius": 52.0, "color": alert_red, "intensity": 0.22, "pulse_amp": 0.45},
					{"rel_pos": Vector2(0.86, 0.10), "radius": 52.0, "color": alert_red, "intensity": 0.22, "pulse_amp": 0.45, "phase": 3.14},
					{"rel_pos": Vector2(0.14, 0.90), "radius": 52.0, "color": alert_red, "intensity": 0.22, "pulse_amp": 0.45, "phase": 3.14},
					{"rel_pos": Vector2(0.86, 0.90), "radius": 52.0, "color": alert_red, "intensity": 0.22, "pulse_amp": 0.45},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 1.1},
			"particles": {
				"enabled": true,
				"style": "sparks",
				"count": 14,
				"speed_min": 18.0,
				"speed_max": 40.0,
				"direction": Vector2(0.0, 1.0),
				"spread_deg": 65.0,
				"lifetime_min": 1.0,
				"lifetime_max": 2.0,
				"opacity_min": 0.20,
				"opacity_max": 0.45,
				"size_min": 1.5,
				"size_max": 2.8,
				"color_primary": alert_red,
				"color_secondary": cyan,
				"spawn_area": "edges",
				"behavior": "pulse",
			},
			"decorations": [
				{"type": "security_turrets"},
			],
			"boss_presentation": {"enabled": false},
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
			"accent_secondary_color": violet,
			"hull_color": Color(0.105882, 0.129412, 0.258824, 1),
			"background": {"mode": "industrial_bay", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": violet,
				"ambient_alpha": 0.07,
				"edge_rim_alpha": 0.12,
				"pulse_speed": 1.2,
				"sources": [
					{"rel_pos": Vector2(0.5, 0.08), "radius": 82.0, "color": Color(0.219608, 0.741176, 0.972549, 1), "intensity": 0.15, "pulse_amp": 0.15},
					{"rel_pos": Vector2(0.5, 0.92), "radius": 82.0, "color": violet, "intensity": 0.15, "pulse_amp": 0.15, "phase": 1.5},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 0.85},
			"particles": {
				"enabled": true,
				"style": "dust",
				"count": 12,
				"speed_min": 6.0,
				"speed_max": 14.0,
				"direction": Vector2(0.2, -1.0),
				"spread_deg": 40.0,
				"lifetime_min": 2.6,
				"lifetime_max": 4.8,
				"opacity_min": 0.14,
				"opacity_max": 0.30,
				"size_min": 1.5,
				"size_max": 2.6,
				"color_primary": Color(0.219608, 0.741176, 0.972549, 1),
				"color_secondary": violet,
				"spawn_area": "full",
				"behavior": "drift",
			},
			"decorations": [
				{"type": "habitat_alcoves"},
			],
			"boss_presentation": {"enabled": false},
		},
		"w1_research_lab": {
			"id": "w1_research_lab",
			"name": "Research Laboratory",
			"variant": "research_lab",
			"animated": true,
			"backdrop_color": Color(0.0235294, 0.0588235, 0.109804, 1),
			"playfield_color": Color(0.0431373, 0.101961, 0.172549, 1),
			"wall_color": mint,
			"center_line_color": Color(0.141176, 0.376471, 0.478431, 1),
			"accent_primary_color": mint,
			"accent_secondary_color": Color(0.219608, 0.741176, 0.972549, 1),
			"hull_color": Color(0.0705882, 0.156863, 0.243137, 1),
			"background": {"mode": "research_bay", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": mint,
				"ambient_alpha": 0.08,
				"edge_rim_alpha": 0.16,
				"pulse_speed": 2.0,
				"sources": [
					{"rel_pos": Vector2(0.28, 0.22), "radius": 72.0, "color": mint, "intensity": 0.20, "pulse_amp": 0.2},
					{"rel_pos": Vector2(0.72, 0.78), "radius": 72.0, "color": cyan, "intensity": 0.20, "pulse_amp": 0.2, "phase": 1.2},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 1.0},
			"particles": {
				"enabled": true,
				"style": "bubbles",
				"count": 18,
				"speed_min": 14.0,
				"speed_max": 30.0,
				"direction": Vector2(0.0, -1.0),
				"spread_deg": 18.0,
				"lifetime_min": 1.8,
				"lifetime_max": 3.4,
				"opacity_min": 0.18,
				"opacity_max": 0.44,
				"size_min": 2.0,
				"size_max": 4.2,
				"color_primary": mint,
				"color_secondary": cyan,
				"spawn_area": "full",
				"behavior": "pulse",
			},
			"decorations": [
				{"type": "cryo_pods"},
			],
			"boss_presentation": {"enabled": false},
		},
		"w1_reactor_core": {
			"id": "w1_reactor_core",
			"name": "Reactor Core",
			"variant": "reactor_core",
			"animated": true,
			"backdrop_color": Color(0.0352941, 0.027451, 0.105882, 1),
			"playfield_color": Color(0.0627451, 0.054902, 0.168627, 1),
			"wall_color": cyan,
			"right_goal_color": Color(0.658824, 0.333333, 0.968627, 0.42),
			"center_line_color": Color(0.278431, 0.243137, 0.517647, 1),
			"accent_primary_color": cyan,
			"accent_secondary_color": Color(0.658824, 0.333333, 0.968627, 1),
			"hull_color": Color(0.109804, 0.0941176, 0.266667, 1),
			"background": {"mode": "energy_nexus", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": cyan,
				"ambient_alpha": 0.09,
				"edge_rim_alpha": 0.18,
				"pulse_speed": 2.8,
				"sources": [
					{"rel_pos": Vector2(0.5, 0.5), "radius": 116.0, "color": cyan, "intensity": 0.28, "pulse_amp": 0.35},
					{"rel_pos": Vector2(0.5, 0.5), "radius": 72.0, "color": violet, "intensity": 0.24, "pulse_amp": 0.25, "phase": 1.6},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 1.2},
			"particles": {
				"enabled": true,
				"style": "energy",
				"count": 26,
				"speed_min": 18.0,
				"speed_max": 38.0,
				"direction": Vector2(0.0, -1.0),
				"spread_deg": 180.0,
				"lifetime_min": 1.6,
				"lifetime_max": 3.0,
				"opacity_min": 0.24,
				"opacity_max": 0.56,
				"size_min": 2.0,
				"size_max": 4.0,
				"color_primary": cyan,
				"color_secondary": Color(0.658824, 0.333333, 0.968627, 1),
				"spawn_area": "center",
				"behavior": "orbit",
			},
			"decorations": [
				{"type": "reactor_core"},
			],
			"boss_presentation": {"enabled": false},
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
			"accent_secondary_color": amber,
			"hull_color": Color(0.0862745, 0.129412, 0.262745, 1),
			"background": {"mode": "command_deck", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": Color(0.219608, 0.741176, 0.972549, 1),
				"ambient_alpha": 0.07,
				"edge_rim_alpha": 0.16,
				"pulse_speed": 2.0,
				"sources": [
					{"rel_pos": Vector2(0.5, 0.26), "radius": 82.0, "color": cyan, "intensity": 0.18, "pulse_amp": 0.2},
					{"rel_pos": Vector2(0.5, 0.50), "radius": 68.0, "color": amber, "intensity": 0.14, "pulse_amp": 0.2, "phase": 1.0},
					{"rel_pos": Vector2(0.5, 0.74), "radius": 82.0, "color": cyan, "intensity": 0.18, "pulse_amp": 0.2, "phase": 2.0},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 1.05},
			"particles": {
				"enabled": true,
				"style": "stars",
				"count": 16,
				"speed_min": 8.0,
				"speed_max": 22.0,
				"direction": Vector2(-1.0, 0.0),
				"spread_deg": 18.0,
				"lifetime_min": 2.0,
				"lifetime_max": 3.8,
				"opacity_min": 0.18,
				"opacity_max": 0.45,
				"size_min": 1.5,
				"size_max": 3.0,
				"color_primary": cyan,
				"color_secondary": amber,
				"spawn_area": "full",
				"behavior": "drift",
			},
			"decorations": [
				{"type": "starfield_windows", "layout": "bridge"},
				{"type": "bridge_consoles"},
			],
			"boss_presentation": {"enabled": false},
		},
		"w1_alien_throne": {
			"id": "w1_alien_throne",
			"name": "Alien Throne / Ship Core",
			"variant": "alien_throne",
			"animated": true,
			"is_boss": true,
			"backdrop_color": Color(0.0352941, 0.0156863, 0.0862745, 1),
			"playfield_color": Color(0.0705882, 0.0352941, 0.145098, 1),
			"wall_color": magenta,
			"left_goal_color": Color(0.133333, 0.827451, 0.933333, 0.45),
			"right_goal_color": Color(0.85098, 0.27451, 0.937255, 0.5),
			"center_line_color": Color(0.415686, 0.196078, 0.580392, 1),
			"ai_paddle_color": Color(0.92549, 0.282353, 0.6, 1),
			"accent_primary_color": magenta,
			"accent_secondary_color": cyan,
			"hull_color": Color(0.137255, 0.0705882, 0.258824, 1),
			"background": {"mode": "sanctum_core", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": magenta,
				"ambient_alpha": 0.10,
				"edge_rim_alpha": 0.22,
				"pulse_speed": 2.6,
				"sources": [
					{"rel_pos": Vector2(0.50, 0.50), "radius": 124.0, "color": magenta, "intensity": 0.30, "pulse_amp": 0.32},
					{"rel_pos": Vector2(0.82, 0.50), "radius": 86.0, "color": Color(0.92549, 0.282353, 0.6, 1), "intensity": 0.22, "pulse_amp": 0.28, "phase": 1.1},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 1.25},
			"particles": {
				"enabled": true,
				"style": "energy",
				"count": 30,
				"speed_min": 20.0,
				"speed_max": 44.0,
				"direction": Vector2(0.0, -1.0),
				"spread_deg": 180.0,
				"lifetime_min": 1.5,
				"lifetime_max": 3.0,
				"opacity_min": 0.24,
				"opacity_max": 0.60,
				"size_min": 2.0,
				"size_max": 4.2,
				"color_primary": magenta,
				"color_secondary": cyan,
				"spawn_area": "center",
				"behavior": "orbit",
			},
			"decorations": [
				{"type": "alien_throne_dais"},
			],
			"boss_presentation": {
				"enabled": true,
				"title": "THE XENO OVERLORD",
				"intro_banner": "OVERLORD ENCOUNTER",
				"victory_banner": "SHIP CORE SECURED!",
				"aura_color": magenta,
				"secondary_color": cyan,
				"aura_intensity": 1.15,
				"pulse_speed": 2.6,
				"orbit_count": 4,
			},
		},
	}
	return theme


static func _build_world_2_power_plant_theme() -> WorldThemeData:
	var theme := WorldThemeData.new()
	theme.theme_id = WORLD_2_THEME_ID
	theme.world_id = "world_02"
	theme.display_name = "The Power Plant"
	theme.backdrop_color = Color(0.0313726, 0.0431373, 0.0705882, 1)
	theme.playfield_color = Color(0.0509804, 0.0705882, 0.113725, 1)
	theme.center_line_color = Color(0.203922, 0.278431, 0.376471, 1)
	theme.wall_color = Color(0.180392, 0.878431, 0.988235, 1)
	theme.left_goal_color = Color(0.180392, 0.878431, 0.988235, 0.38)
	theme.right_goal_color = Color(1.0, 0.784314, 0.156863, 0.42)
	theme.player_paddle_color = Color(0.219608, 0.878431, 0.988235, 1)
	theme.ai_paddle_color = Color(0.992157, 0.501961, 0.235294, 1)
	theme.ball_color = Color(1.0, 0.890196, 0.223529, 1)
	theme.accent_primary_color = Color(1.0, 0.858824, 0.160784, 1)
	theme.accent_secondary_color = Color(0.180392, 0.898039, 1.0, 1)
	theme.audio_config = {
		"ambient_profile": "power_plant_hum",
		"paddle_sfx_profile": "arc_ping",
	}

	var volt_yellow := Color(1.0, 0.858824, 0.160784, 1)
	var arc_cyan := Color(0.180392, 0.898039, 1.0, 1)
	var amber_warn := Color(0.980392, 0.576471, 0.121569, 1)
	var overload_orange := Color(0.988235, 0.392157, 0.180392, 1)
	var steel_slate := Color(0.0980392, 0.129412, 0.188235, 1)
	var dim_amber := Color(0.686275, 0.509804, 0.164706, 1)
	var mag_violet := Color(0.658824, 0.333333, 0.968627, 1)

	theme.environments = {
		"w2_cold_start": {
			"id": "w2_cold_start",
			"name": "Cold Start",
			"variant": "cold_start",
			"animated": true,
			"backdrop_color": Color(0.027451, 0.0392157, 0.0666667, 1),
			"playfield_color": Color(0.0470588, 0.0666667, 0.109804, 1),
			"wall_color": arc_cyan,
			"center_line_color": Color(0.192157, 0.278431, 0.388235, 1),
			"accent_primary_color": volt_yellow,
			"accent_secondary_color": arc_cyan,
			"hull_color": steel_slate,
			"background": {"mode": "power_plant", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": arc_cyan,
				"ambient_alpha": 0.06,
				"edge_rim_alpha": 0.14,
				"pulse_speed": 1.6,
				"sources": [
					{"rel_pos": Vector2(0.5, 0.20), "radius": 72.0, "color": arc_cyan, "intensity": 0.16, "pulse_amp": 0.22},
					{"rel_pos": Vector2(0.5, 0.80), "radius": 72.0, "color": volt_yellow, "intensity": 0.14, "pulse_amp": 0.22, "phase": 1.4},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 0.95},
			"particles": {
				"enabled": true,
				"style": "sparks",
				"count": 14,
				"speed_min": 10.0,
				"speed_max": 24.0,
				"direction": Vector2(0.0, -1.0),
				"spread_deg": 30.0,
				"lifetime_min": 1.4,
				"lifetime_max": 2.8,
				"opacity_min": 0.18,
				"opacity_max": 0.40,
				"size_min": 1.5,
				"size_max": 2.8,
				"color_primary": volt_yellow,
				"color_secondary": arc_cyan,
				"spawn_area": "edges",
				"behavior": "drift",
			},
			"decorations": [
				{"type": "power_generators", "pulse_rate": 1.6, "glow_alpha": 0.28},
				{"type": "warning_beacons", "strobe_speed": 1.5},
			],
			"boss_presentation": {"enabled": false},
		},
		"w2_live_wire": {
			"id": "w2_live_wire",
			"name": "Live Wire",
			"variant": "live_wire",
			"animated": true,
			"backdrop_color": Color(0.027451, 0.0431373, 0.0745098, 1),
			"playfield_color": Color(0.0470588, 0.0745098, 0.12549, 1),
			"wall_color": volt_yellow,
			"center_line_color": Color(0.243137, 0.305882, 0.376471, 1),
			"accent_primary_color": volt_yellow,
			"accent_secondary_color": arc_cyan,
			"hull_color": Color(0.105882, 0.137255, 0.203922, 1),
			"background": {"mode": "power_plant", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": volt_yellow,
				"ambient_alpha": 0.06,
				"edge_rim_alpha": 0.16,
				"pulse_speed": 2.4,
				"sources": [
					{"rel_pos": Vector2(0.25, 0.30), "radius": 66.0, "color": volt_yellow, "intensity": 0.18, "pulse_amp": 0.28},
					{"rel_pos": Vector2(0.75, 0.70), "radius": 66.0, "color": arc_cyan, "intensity": 0.18, "pulse_amp": 0.28, "phase": 1.1},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 1.1},
			"particles": {
				"enabled": true,
				"style": "energy",
				"count": 18,
				"speed_min": 24.0,
				"speed_max": 52.0,
				"direction": Vector2(1.0, 0.0),
				"spread_deg": 12.0,
				"lifetime_min": 1.2,
				"lifetime_max": 2.2,
				"opacity_min": 0.20,
				"opacity_max": 0.48,
				"size_min": 1.8,
				"size_max": 3.4,
				"color_primary": volt_yellow,
				"color_secondary": arc_cyan,
				"spawn_area": "conduits",
				"behavior": "stream",
			},
			"decorations": [
				{"type": "power_conduits", "damaged": false},
			],
			"boss_presentation": {"enabled": false},
		},
		"w2_power_surge": {
			"id": "w2_power_surge",
			"name": "Power Surge",
			"variant": "power_surge",
			"animated": true,
			"backdrop_color": Color(0.0352941, 0.0431373, 0.0705882, 1),
			"playfield_color": Color(0.0588235, 0.0705882, 0.117647, 1),
			"wall_color": Color(0.247059, 0.905882, 0.996078, 1),
			"center_line_color": Color(0.270588, 0.309804, 0.388235, 1),
			"accent_primary_color": volt_yellow,
			"accent_secondary_color": amber_warn,
			"hull_color": Color(0.117647, 0.141176, 0.203922, 1),
			"background": {"mode": "power_plant", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": volt_yellow,
				"ambient_alpha": 0.08,
				"edge_rim_alpha": 0.18,
				"pulse_speed": 2.8,
				"sources": [
					{"rel_pos": Vector2(0.50, 0.50), "radius": 100.0, "color": volt_yellow, "intensity": 0.22, "pulse_amp": 0.35},
					{"rel_pos": Vector2(0.50, 0.14), "radius": 62.0, "color": arc_cyan, "intensity": 0.16, "pulse_amp": 0.28, "phase": 1.5},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 1.2},
			"particles": {
				"enabled": true,
				"style": "energy",
				"count": 20,
				"speed_min": 18.0,
				"speed_max": 38.0,
				"direction": Vector2(0.0, -1.0),
				"spread_deg": 45.0,
				"lifetime_min": 1.2,
				"lifetime_max": 2.4,
				"opacity_min": 0.20,
				"opacity_max": 0.50,
				"size_min": 1.8,
				"size_max": 3.6,
				"color_primary": volt_yellow,
				"color_secondary": arc_cyan,
				"spawn_area": "center",
				"behavior": "pulse",
			},
			"decorations": [
				{"type": "power_generators", "pulse_rate": 2.9, "glow_alpha": 0.40},
				{"type": "power_conduits", "damaged": false},
			],
			"boss_presentation": {"enabled": false},
		},
		"w2_conduit_break": {
			"id": "w2_conduit_break",
			"name": "Conduit Break",
			"variant": "conduit_break",
			"animated": true,
			"backdrop_color": Color(0.0392157, 0.0392157, 0.0666667, 1),
			"playfield_color": Color(0.0627451, 0.0666667, 0.105882, 1),
			"wall_color": amber_warn,
			"center_line_color": Color(0.286275, 0.278431, 0.360784, 1),
			"accent_primary_color": amber_warn,
			"accent_secondary_color": arc_cyan,
			"hull_color": Color(0.12549, 0.133333, 0.188235, 1),
			"background": {"mode": "power_plant", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": amber_warn,
				"ambient_alpha": 0.07,
				"edge_rim_alpha": 0.16,
				"pulse_speed": 3.0,
				"sources": [
					{"rel_pos": Vector2(0.18, 0.26), "radius": 58.0, "color": amber_warn, "intensity": 0.20, "pulse_amp": 0.40},
					{"rel_pos": Vector2(0.82, 0.74), "radius": 58.0, "color": arc_cyan, "intensity": 0.18, "pulse_amp": 0.35, "phase": 2.0},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 1.15},
			"particles": {
				"enabled": true,
				"style": "sparks",
				"count": 20,
				"speed_min": 20.0,
				"speed_max": 48.0,
				"direction": Vector2(0.2, 1.0),
				"spread_deg": 75.0,
				"lifetime_min": 0.9,
				"lifetime_max": 1.9,
				"opacity_min": 0.24,
				"opacity_max": 0.52,
				"size_min": 1.5,
				"size_max": 3.0,
				"color_primary": volt_yellow,
				"color_secondary": overload_orange,
				"spawn_area": "conduits",
				"behavior": "drift",
			},
			"decorations": [
				{"type": "power_conduits", "damaged": true},
				{"type": "warning_beacons", "strobe_speed": 3.0},
			],
			"boss_presentation": {"enabled": false},
		},
		"w2_static_cling": {
			"id": "w2_static_cling",
			"name": "Static Cling",
			"variant": "static_cling",
			"animated": true,
			"backdrop_color": Color(0.0235294, 0.0352941, 0.0627451, 1),
			"playfield_color": Color(0.0431373, 0.0627451, 0.105882, 1),
			"wall_color": arc_cyan,
			"center_line_color": Color(0.219608, 0.278431, 0.423529, 1),
			"accent_primary_color": arc_cyan,
			"accent_secondary_color": mag_violet,
			"hull_color": Color(0.0862745, 0.113725, 0.176471, 1),
			"background": {"mode": "power_plant", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": arc_cyan,
				"ambient_alpha": 0.07,
				"edge_rim_alpha": 0.16,
				"pulse_speed": 2.4,
				"sources": [
					{"rel_pos": Vector2(0.14, 0.14), "radius": 62.0, "color": arc_cyan, "intensity": 0.20, "pulse_amp": 0.30},
					{"rel_pos": Vector2(0.86, 0.14), "radius": 62.0, "color": mag_violet, "intensity": 0.20, "pulse_amp": 0.30, "phase": 1.2},
					{"rel_pos": Vector2(0.14, 0.86), "radius": 62.0, "color": mag_violet, "intensity": 0.20, "pulse_amp": 0.30, "phase": 1.2},
					{"rel_pos": Vector2(0.86, 0.86), "radius": 62.0, "color": arc_cyan, "intensity": 0.20, "pulse_amp": 0.30},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 1.1},
			"particles": {
				"enabled": true,
				"style": "energy",
				"count": 20,
				"speed_min": 14.0,
				"speed_max": 32.0,
				"direction": Vector2(0.0, -1.0),
				"spread_deg": 180.0,
				"lifetime_min": 1.5,
				"lifetime_max": 2.8,
				"opacity_min": 0.20,
				"opacity_max": 0.48,
				"size_min": 1.8,
				"size_max": 3.4,
				"color_primary": arc_cyan,
				"color_secondary": mag_violet,
				"spawn_area": "edges",
				"behavior": "pulse",
			},
			"decorations": [
				{"type": "tesla_coils", "magnetic": true},
			],
			"boss_presentation": {"enabled": false},
		},
		"w2_overload": {
			"id": "w2_overload",
			"name": "Overload",
			"variant": "overload",
			"animated": true,
			"backdrop_color": Color(0.0431373, 0.0392157, 0.0588235, 1),
			"playfield_color": Color(0.0705882, 0.0627451, 0.0980392, 1),
			"wall_color": volt_yellow,
			"right_goal_color": Color(0.988235, 0.392157, 0.180392, 0.46),
			"center_line_color": Color(0.329412, 0.294118, 0.360784, 1),
			"accent_primary_color": volt_yellow,
			"accent_secondary_color": overload_orange,
			"hull_color": Color(0.137255, 0.12549, 0.172549, 1),
			"background": {"mode": "power_plant", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": volt_yellow,
				"ambient_alpha": 0.09,
				"edge_rim_alpha": 0.20,
				"pulse_speed": 3.2,
				"sources": [
					{"rel_pos": Vector2(0.50, 0.50), "radius": 114.0, "color": volt_yellow, "intensity": 0.26, "pulse_amp": 0.38},
					{"rel_pos": Vector2(0.50, 0.50), "radius": 72.0, "color": overload_orange, "intensity": 0.22, "pulse_amp": 0.32, "phase": 1.6},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 1.25},
			"particles": {
				"enabled": true,
				"style": "sparks",
				"count": 24,
				"speed_min": 22.0,
				"speed_max": 48.0,
				"direction": Vector2(0.0, -1.0),
				"spread_deg": 180.0,
				"lifetime_min": 1.2,
				"lifetime_max": 2.4,
				"opacity_min": 0.24,
				"opacity_max": 0.56,
				"size_min": 1.8,
				"size_max": 3.8,
				"color_primary": volt_yellow,
				"color_secondary": overload_orange,
				"spawn_area": "center",
				"behavior": "orbit",
			},
			"decorations": [
				{"type": "power_generators", "pulse_rate": 3.4, "glow_alpha": 0.44},
				{"type": "tesla_coils"},
			],
			"boss_presentation": {"enabled": false},
		},
		"w2_brownout": {
			"id": "w2_brownout",
			"name": "Brownout",
			"variant": "brownout",
			"animated": true,
			"backdrop_color": Color(0.0235294, 0.027451, 0.0431373, 1),
			"playfield_color": Color(0.0392157, 0.0470588, 0.0705882, 1),
			"wall_color": dim_amber,
			"center_line_color": Color(0.180392, 0.196078, 0.258824, 1),
			"accent_primary_color": dim_amber,
			"accent_secondary_color": Color(0.160784, 0.52549, 0.643137, 1),
			"hull_color": Color(0.0784314, 0.0901961, 0.133333, 1),
			"background": {"mode": "power_plant", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": dim_amber,
				"ambient_alpha": 0.04,
				"edge_rim_alpha": 0.10,
				"pulse_speed": 1.1,
				"sources": [
					{"rel_pos": Vector2(0.24, 0.24), "radius": 58.0, "color": dim_amber, "intensity": 0.12, "pulse_amp": 0.45},
					{"rel_pos": Vector2(0.76, 0.76), "radius": 58.0, "color": Color(0.160784, 0.52549, 0.643137, 1), "intensity": 0.12, "pulse_amp": 0.45, "phase": 1.8},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.06, "speed_scale": 0.8},
			"particles": {
				"enabled": true,
				"style": "dust",
				"count": 12,
				"speed_min": 6.0,
				"speed_max": 16.0,
				"direction": Vector2(0.0, 1.0),
				"spread_deg": 35.0,
				"lifetime_min": 2.2,
				"lifetime_max": 4.0,
				"opacity_min": 0.14,
				"opacity_max": 0.30,
				"size_min": 1.5,
				"size_max": 2.6,
				"color_primary": dim_amber,
				"color_secondary": arc_cyan,
				"spawn_area": "full",
				"behavior": "drift",
			},
			"decorations": [
				{"type": "power_generators", "pulse_rate": 1.1, "glow_alpha": 0.18, "brownout": true},
				{"type": "warning_beacons", "strobe_speed": 1.2},
			],
			"boss_presentation": {"enabled": false},
		},
		"w2_arc_jump": {
			"id": "w2_arc_jump",
			"name": "Arc Jump",
			"variant": "arc_jump",
			"animated": true,
			"backdrop_color": Color(0.0235294, 0.0431373, 0.0862745, 1),
			"playfield_color": Color(0.0431373, 0.0784314, 0.141176, 1),
			"wall_color": arc_cyan,
			"center_line_color": Color(0.219608, 0.376471, 0.494118, 1),
			"accent_primary_color": arc_cyan,
			"accent_secondary_color": volt_yellow,
			"hull_color": Color(0.0941176, 0.14902, 0.235294, 1),
			"background": {"mode": "power_plant", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": arc_cyan,
				"ambient_alpha": 0.08,
				"edge_rim_alpha": 0.18,
				"pulse_speed": 3.0,
				"sources": [
					{"rel_pos": Vector2(0.50, 0.26), "radius": 78.0, "color": arc_cyan, "intensity": 0.22, "pulse_amp": 0.35},
					{"rel_pos": Vector2(0.50, 0.74), "radius": 78.0, "color": volt_yellow, "intensity": 0.20, "pulse_amp": 0.35, "phase": 1.4},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 1.2},
			"particles": {
				"enabled": true,
				"style": "sparks",
				"count": 22,
				"speed_min": 26.0,
				"speed_max": 58.0,
				"direction": Vector2(1.0, 0.0),
				"spread_deg": 24.0,
				"lifetime_min": 0.9,
				"lifetime_max": 1.8,
				"opacity_min": 0.24,
				"opacity_max": 0.56,
				"size_min": 1.8,
				"size_max": 3.6,
				"color_primary": arc_cyan,
				"color_secondary": volt_yellow,
				"spawn_area": "conduits",
				"behavior": "stream",
			},
			"decorations": [
				{"type": "tesla_coils"},
				{"type": "power_conduits", "damaged": false},
			],
			"boss_presentation": {"enabled": false},
		},
		"w2_grid_failure": {
			"id": "w2_grid_failure",
			"name": "Grid Failure",
			"variant": "grid_failure",
			"animated": true,
			"backdrop_color": Color(0.0470588, 0.0313726, 0.0588235, 1),
			"playfield_color": Color(0.0745098, 0.0509804, 0.0941176, 1),
			"wall_color": overload_orange,
			"right_goal_color": Color(0.988235, 0.313726, 0.235294, 0.48),
			"center_line_color": Color(0.356863, 0.235294, 0.305882, 1),
			"accent_primary_color": overload_orange,
			"accent_secondary_color": volt_yellow,
			"hull_color": Color(0.145098, 0.105882, 0.164706, 1),
			"background": {"mode": "power_plant", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": overload_orange,
				"ambient_alpha": 0.08,
				"edge_rim_alpha": 0.18,
				"pulse_speed": 3.4,
				"sources": [
					{"rel_pos": Vector2(0.16, 0.12), "radius": 62.0, "color": overload_orange, "intensity": 0.22, "pulse_amp": 0.45},
					{"rel_pos": Vector2(0.84, 0.12), "radius": 62.0, "color": volt_yellow, "intensity": 0.20, "pulse_amp": 0.45, "phase": 1.6},
					{"rel_pos": Vector2(0.16, 0.88), "radius": 62.0, "color": volt_yellow, "intensity": 0.20, "pulse_amp": 0.45, "phase": 1.6},
					{"rel_pos": Vector2(0.84, 0.88), "radius": 62.0, "color": overload_orange, "intensity": 0.22, "pulse_amp": 0.45},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 1.25},
			"particles": {
				"enabled": true,
				"style": "sparks",
				"count": 24,
				"speed_min": 24.0,
				"speed_max": 52.0,
				"direction": Vector2(0.0, 1.0),
				"spread_deg": 90.0,
				"lifetime_min": 0.9,
				"lifetime_max": 2.0,
				"opacity_min": 0.24,
				"opacity_max": 0.54,
				"size_min": 1.8,
				"size_max": 3.6,
				"color_primary": overload_orange,
				"color_secondary": volt_yellow,
				"spawn_area": "edges",
				"behavior": "pulse",
			},
			"decorations": [
				{"type": "power_conduits", "damaged": true},
				{"type": "warning_beacons", "strobe_speed": 3.6},
				{"type": "power_generators", "pulse_rate": 3.2, "glow_alpha": 0.36},
			],
			"boss_presentation": {"enabled": false},
		},
		"w2_voltberus_chamber": {
			"id": "w2_voltberus_chamber",
			"name": "Voltberus Chamber",
			"variant": "voltberus_chamber",
			"animated": true,
			"is_boss": true,
			"backdrop_color": Color(0.0313726, 0.0392157, 0.0745098, 1),
			"playfield_color": Color(0.054902, 0.0705882, 0.129412, 1),
			"wall_color": volt_yellow,
			"left_goal_color": Color(0.180392, 0.898039, 1.0, 0.45),
			"right_goal_color": Color(1.0, 0.823529, 0.160784, 0.52),
			"center_line_color": Color(0.329412, 0.388235, 0.470588, 1),
			"ai_paddle_color": Color(1.0, 0.784314, 0.156863, 1),
			"accent_primary_color": volt_yellow,
			"accent_secondary_color": arc_cyan,
			"hull_color": Color(0.113725, 0.141176, 0.219608, 1),
			"background": {"mode": "power_plant", "show_hull_apron": true},
			"lighting": {
				"enabled": true,
				"ambient_color": volt_yellow,
				"ambient_alpha": 0.09,
				"edge_rim_alpha": 0.20,
				"pulse_speed": 2.8,
				"sources": [
					{"rel_pos": Vector2(0.50, 0.50), "radius": 122.0, "color": volt_yellow, "intensity": 0.28, "pulse_amp": 0.32},
					{"rel_pos": Vector2(0.84, 0.50), "radius": 88.0, "color": arc_cyan, "intensity": 0.24, "pulse_amp": 0.30, "phase": 1.2},
				],
			},
			"animation": {"enabled": true, "update_interval": 0.05, "speed_scale": 1.25},
			"particles": {
				"enabled": true,
				"style": "energy",
				"count": 28,
				"speed_min": 20.0,
				"speed_max": 44.0,
				"direction": Vector2(0.0, -1.0),
				"spread_deg": 180.0,
				"lifetime_min": 1.4,
				"lifetime_max": 2.8,
				"opacity_min": 0.24,
				"opacity_max": 0.58,
				"size_min": 2.0,
				"size_max": 4.0,
				"color_primary": volt_yellow,
				"color_secondary": arc_cyan,
				"spawn_area": "center",
				"behavior": "orbit",
			},
			"decorations": [
				{"type": "voltberus_chamber"},
				{"type": "warning_beacons", "strobe_speed": 2.8},
			],
			"boss_presentation": {
				"enabled": true,
				"title": "VOLTBERUS",
				"intro_banner": "GUARDIAN ENCOUNTER",
				"victory_banner": "POWER PLANT STABILIZED!",
				"aura_color": volt_yellow,
				"secondary_color": arc_cyan,
				"aura_intensity": 1.15,
				"pulse_speed": 2.8,
				"orbit_count": 3,
			},
		},
	}
	return theme


static func _build_placeholder_world_theme(world_id: String) -> WorldThemeData:
	var theme := get_quick_match_theme()
	theme.theme_id = "placeholder_%s" % world_id
	theme.world_id = world_id
	theme.display_name = "Placeholder Theme (%s)" % world_id
	return theme
