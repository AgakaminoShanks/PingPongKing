# PingPongKing — Universal World Theme & Effects Architecture (Stage 4C)

## Overview
PingPongKing renders all campaign environments through a single data-driven 2D presentation pipeline inside `PongMatch` (`scenes/game/pong_match.tscn`):

1. **`WorldThemeData` (`scripts/themes/world_theme_data.gd`)**: Resource holding base court/paddle/ball palettes plus per-level environment dictionaries and normalized profile accessors (`get_background_profile`, `get_lighting_profile`, `get_animation_profile`, `get_particle_profile`, `get_decorations_profile`, `get_boss_profile`).
2. **`WorldThemeCatalog` (`scripts/themes/world_theme_catalog.gd`)**: Maps world IDs (`world_01`–`world_10`) and Quick Match (`""`) to `WorldThemeData` definitions with safe fallback resolution.
3. **`WorldThemeEffects` (`scripts/themes/world_theme_effects.gd`)**: Fixed-capacity (`MAX_POOL_SIZE = 40`) `PackedFloat32Array`/`PackedInt32Array` particle pool updated in-place with zero per-frame allocations.
4. **`WorldThemeObjects` (`scripts/themes/world_theme_objects.gd`)**: Stateless 2D drawing helpers for reusable background layers, environmental object descriptors, simulated 2D glow/rim lighting, and boss auras.
5. **`WorldThemeRenderer` (`scripts/themes/world_theme_renderer.gd`)**: `Node2D` mounted inside `Arena` immediately after `PlayfieldFill` and before `CenterLine`, preserving strict draw order:
   `OuterBackdrop / PlayfieldFill -> WorldThemeRenderer (Background -> Objects -> Particles -> 2D Lighting & Boss Aura) -> Arena Lines/Walls -> Paddles & Ball -> MatchHUD`.

## Environment Configuration Schema

Each entry in `theme.environments[environment_id]` supports:

```gdscript
"w2_coral_lagoon": {
	"id": "w2_coral_lagoon",
	"name": "Coral Lagoon",
	"variant": "coral_lagoon",
	"animated": true,
	"backdrop_color": Color(...),
	"playfield_color": Color(...),
	"wall_color": Color(...),
	"center_line_color": Color(...),
	"accent_primary_color": Color(...),
	"accent_secondary_color": Color(...),
	"hull_color": Color(...),
	"background": {
		"mode": "deep_space | industrial_bay | energy_nexus | research_bay | command_deck | sanctum_core | none",
		"star_count": 28,
		"nebula_opacity": 0.12,
		"show_hull_apron": true,
	},
	"lighting": {
		"enabled": true,
		"ambient_color": Color(...),
		"ambient_alpha": 0.08,
		"edge_rim_alpha": 0.14,
		"pulse_speed": 1.8,
		"sources": [
			{"rel_pos": Vector2(0.5, 0.5), "radius": 84.0, "color": Color(...), "intensity": 0.22, "pulse_amp": 0.25, "phase": 0.0},
		],
	},
	"animation": {
		"enabled": true,
		"update_interval": 0.05,
		"speed_scale": 1.0,
		"reduced_mode_static": true,
	},
	"particles": {
		"enabled": true,
		"style": "stars | sparks | energy | dust | bubbles",
		"count": 18,
		"speed_min": 10.0,
		"speed_max": 26.0,
		"direction": Vector2(0.0, 1.0),
		"spread_deg": 25.0,
		"lifetime_min": 1.8,
		"lifetime_max": 3.6,
		"opacity_min": 0.16,
		"opacity_max": 0.44,
		"size_min": 1.5,
		"size_max": 3.2,
		"color_primary": Color(...),
		"color_secondary": Color(...),
		"spawn_area": "full | center | edges | conduits | upper",
		"behavior": "drift | pulse | stream | orbit",
	},
	"decorations": [
		{"type": "starfield_windows", "layout": "hangar"},
	],
	"boss_presentation": {
		"enabled": false,
		"title": "",
		"intro_banner": "",
		"victory_banner": "",
		"aura_color": Color(...),
		"secondary_color": Color(...),
		"aura_intensity": 1.0,
		"pulse_speed": 2.4,
		"orbit_count": 4,
	},
}
```

## How to Add a New World (`world_02`–`world_10`)
1. **Define theme data** in `WorldThemeCatalog` (`_build_world_2_*_theme()`) with world palettes and 10 environment dictionaries using existing `background.mode`, `lighting`, `particles`, `decorations`, and optional `boss_presentation` keys.
2. **Route `world_id`** in `WorldThemeCatalog.get_theme_for_world(world_id)`.
3. **Add world & level specs** in `CampaignCatalog` (`WORLD_SPECS` and `WORLD_N_SPECS`) with matching `theme_id` and `environment_id` strings, setting `is_placeholder = false` when ready.
4. **Add custom object types only when unique**: if a world needs a brand-new architectural motif not already provided by `WorldThemeObjects`, add a static `_draw_*` helper and `match` branch in `WorldThemeObjects.draw_decorations()`.

## Performance & Safety Safeguards
- **Compatibility Renderer Safe**: pure 2D `CanvasItem` draw primitives (`draw_rect`, `draw_line`, `draw_circle`, `draw_arc`) — zero 3D lights and zero full-screen shaders.
- **Throttled Updates**: `HIGH` mode caps animation redraws to `update_interval` (`0.05s`), `STANDARD` caps to `>= 0.066s`, and `REDUCED` (or `set_animation_enabled(false)`) stops `_process` redraws while keeping static palette, background, decorations, and reduced particle markers visible.
- **Quick Match Isolation**: `MatchController.configure_quick_match()` always resolves `arcade_classic` / `arcade_default`, keeping `WorldThemeRenderer.visible = false`, 0 particles, and original Stage 2/3C colors.
