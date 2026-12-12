class_name WorldThemeData
extends Resource
## Reusable data-driven presentation configuration for a PingPongKing world.
## Holds base arena/entity palettes, world-level ambient styling, and a dictionary
## of environment variants (one per level) without coupling to gameplay or physics.

@export var theme_id: String = ""
@export var world_id: String = ""
@export var display_name: String = ""
@export var backdrop_color: Color = Color(0.0509804, 0.0666667, 0.121569, 1)
@export var playfield_color: Color = Color(0.0784314, 0.105882, 0.196078, 1)
@export var center_line_color: Color = Color(0.164706, 0.219608, 0.341176, 1)
@export var wall_color: Color = Color(0.219608, 0.741176, 0.972549, 1)
@export var left_goal_color: Color = Color(0.219608, 0.741176, 0.972549, 0.35)
@export var right_goal_color: Color = Color(0.984314, 0.443137, 0.521569, 0.35)
@export var player_paddle_color: Color = Color(0.219608, 0.741176, 0.972549, 1)
@export var ai_paddle_color: Color = Color(0.984314, 0.443137, 0.521569, 1)
@export var ball_color: Color = Color(0.980392, 0.8, 0.0823529, 1)
@export var accent_primary_color: Color = Color(0.219608, 0.741176, 0.972549, 1)
@export var accent_secondary_color: Color = Color(0.658824, 0.333333, 0.968627, 1)
@export var environments: Dictionary = {}
## Metadata reserved for future world-specific audio hooks (not active in Stage 4B).
@export var audio_config: Dictionary = {}


func has_environment(environment_id: String) -> bool:
	return not environment_id.is_empty() and environments.has(environment_id)


func get_environment_config(environment_id: String) -> Dictionary:
	if has_environment(environment_id):
		var entry: Variant = environments[environment_id]
		if entry is Dictionary:
			return (entry as Dictionary).duplicate(true)
	return {}


func get_environment_ids() -> Array[String]:
	var ids: Array[String] = []
	for key_variant in environments.keys():
		ids.append(str(key_variant))
	return ids


func resolve_colors_for_environment(environment_id: String) -> Dictionary:
	var env := get_environment_config(environment_id)
	return {
		"backdrop": env.get("backdrop_color", backdrop_color),
		"playfield": env.get("playfield_color", playfield_color),
		"center_line": env.get("center_line_color", center_line_color),
		"wall": env.get("wall_color", wall_color),
		"left_goal": env.get("left_goal_color", left_goal_color),
		"right_goal": env.get("right_goal_color", right_goal_color),
		"player_paddle": env.get("player_paddle_color", player_paddle_color),
		"ai_paddle": env.get("ai_paddle_color", ai_paddle_color),
		"ball": env.get("ball_color", ball_color),
		"accent_primary": env.get("accent_primary_color", accent_primary_color),
		"accent_secondary": env.get("accent_secondary_color", accent_secondary_color),
	}
