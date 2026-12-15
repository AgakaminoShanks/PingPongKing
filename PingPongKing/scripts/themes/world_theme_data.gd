class_name WorldThemeData
extends Resource
## Reusable data-driven presentation configuration for a PingPongKing world.
## Holds base arena/entity palettes, world-level ambient styling, and a dictionary
## of environment configurations (background, lighting, animation, particles,
## environmental decorations, and optional boss presentation) without coupling
## to gameplay physics, collisions, or campaign progression.

enum QualityTier {
	REDUCED = 0,
	STANDARD = 1,
	HIGH = 2,
}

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
## Metadata reserved for world-specific audio hooks (not active in Stage 4C).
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


func get_background_profile(environment_id: String) -> Dictionary:
	var env := get_environment_config(environment_id)
	var bg_variant: Variant = env.get("background", {})
	var bg: Dictionary = (bg_variant as Dictionary).duplicate(true) if bg_variant is Dictionary else {}
	var variant_key := str(env.get("variant", "none"))
	if not bg.has("mode"):
		bg["mode"] = "none" if variant_key == "none" else "industrial_bay"
	bg["hull_color"] = env.get("hull_color", Color(0.0941176, 0.137255, 0.243137, 1))
	bg["star_count"] = clampi(int(bg.get("star_count", 0)), 0, 64)
	bg["nebula_opacity"] = clampf(float(bg.get("nebula_opacity", 0.0)), 0.0, 0.35)
	bg["show_hull_apron"] = bool(bg.get("show_hull_apron", variant_key != "none"))
	return bg


func get_lighting_profile(environment_id: String) -> Dictionary:
	var env := get_environment_config(environment_id)
	var light_variant: Variant = env.get("lighting", {})
	var light: Dictionary = (light_variant as Dictionary).duplicate(true) if light_variant is Dictionary else {}
	var colors := resolve_colors_for_environment(environment_id)
	light["enabled"] = bool(light.get("enabled", str(env.get("variant", "none")) != "none"))
	light["ambient_color"] = light.get("ambient_color", colors["accent_primary"])
	light["ambient_alpha"] = clampf(float(light.get("ambient_alpha", 0.08)), 0.0, 0.35)
	light["pulse_speed"] = maxf(float(light.get("pulse_speed", 1.8)), 0.0)
	light["edge_rim_alpha"] = clampf(float(light.get("edge_rim_alpha", 0.14)), 0.0, 0.4)
	var sources_variant: Variant = light.get("sources", [])
	light["sources"] = (sources_variant as Array).duplicate(true) if sources_variant is Array else []
	return light


func get_animation_profile(environment_id: String) -> Dictionary:
	var env := get_environment_config(environment_id)
	var anim_variant: Variant = env.get("animation", {})
	var anim: Dictionary = (anim_variant as Dictionary).duplicate(true) if anim_variant is Dictionary else {}
	var legacy_animated := bool(env.get("animated", false))
	anim["enabled"] = bool(anim.get("enabled", legacy_animated))
	anim["update_interval"] = clampf(float(anim.get("update_interval", 0.05)), 0.016, 0.25)
	anim["speed_scale"] = clampf(float(anim.get("speed_scale", 1.0)), 0.1, 3.0)
	anim["reduced_mode_static"] = bool(anim.get("reduced_mode_static", true))
	return anim


func get_particle_profile(environment_id: String) -> Dictionary:
	var env := get_environment_config(environment_id)
	var part_variant: Variant = env.get("particles", {})
	var part: Dictionary = (part_variant as Dictionary).duplicate(true) if part_variant is Dictionary else {}
	var colors := resolve_colors_for_environment(environment_id)
	part["enabled"] = bool(part.get("enabled", false))
	part["style"] = str(part.get("style", "dust"))
	part["count"] = clampi(int(part.get("count", 0)), 0, 40)
	part["speed_min"] = maxf(float(part.get("speed_min", 10.0)), 0.0)
	part["speed_max"] = maxf(float(part.get("speed_max", 28.0)), float(part["speed_min"]))
	part["direction"] = part.get("direction", Vector2(0.0, 1.0))
	part["spread_deg"] = clampf(float(part.get("spread_deg", 25.0)), 0.0, 180.0)
	part["lifetime_min"] = maxf(float(part.get("lifetime_min", 1.8)), 0.2)
	part["lifetime_max"] = maxf(float(part.get("lifetime_max", 4.0)), float(part["lifetime_min"]))
	part["opacity_min"] = clampf(float(part.get("opacity_min", 0.14)), 0.02, 0.85)
	part["opacity_max"] = clampf(float(part.get("opacity_max", 0.42)), float(part["opacity_min"]), 0.9)
	part["size_min"] = clampf(float(part.get("size_min", 1.5)), 1.0, 6.0)
	part["size_max"] = clampf(float(part.get("size_max", 3.0)), float(part["size_min"]), 8.0)
	part["color_primary"] = part.get("color_primary", colors["accent_primary"])
	part["color_secondary"] = part.get("color_secondary", colors["accent_secondary"])
	part["spawn_area"] = str(part.get("spawn_area", "full"))
	part["behavior"] = str(part.get("behavior", "drift"))
	return part


func get_decorations_profile(environment_id: String) -> Array:
	var env := get_environment_config(environment_id)
	var dec_variant: Variant = env.get("decorations", [])
	if dec_variant is Array:
		return (dec_variant as Array).duplicate(true)
	return []


func get_boss_profile(environment_id: String) -> Dictionary:
	var env := get_environment_config(environment_id)
	var boss_variant: Variant = env.get("boss_presentation", {})
	var boss: Dictionary = (boss_variant as Dictionary).duplicate(true) if boss_variant is Dictionary else {}
	var colors := resolve_colors_for_environment(environment_id)
	var is_boss_env := bool(env.get("is_boss", false)) or bool(boss.get("enabled", false))
	boss["enabled"] = is_boss_env
	boss["title"] = str(boss.get("title", ""))
	boss["intro_banner"] = str(boss.get("intro_banner", ""))
	boss["victory_banner"] = str(boss.get("victory_banner", ""))
	boss["aura_color"] = boss.get("aura_color", colors["accent_primary"])
	boss["secondary_color"] = boss.get("secondary_color", colors["accent_secondary"])
	boss["aura_intensity"] = clampf(float(boss.get("aura_intensity", 1.0 if is_boss_env else 0.0)), 0.0, 1.5)
	boss["pulse_speed"] = maxf(float(boss.get("pulse_speed", 2.4)), 0.1)
	boss["orbit_count"] = clampi(int(boss.get("orbit_count", 4 if is_boss_env else 0)), 0, 8)
	return boss


func is_boss_environment(environment_id: String) -> bool:
	return bool(get_boss_profile(environment_id).get("enabled", false))


func validate_environment_config(environment_id: String) -> bool:
	if not has_environment(environment_id):
		return false
	var env := get_environment_config(environment_id)
	return not str(env.get("id", "")).is_empty() and env.has("variant")
