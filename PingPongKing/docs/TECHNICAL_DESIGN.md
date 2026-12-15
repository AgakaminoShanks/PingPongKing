# Technical Design

> Status: Approved direction — Godot 4, Android-first. Detailed implementation decisions are made stage by stage.

## Product target
- Primary platform: Android mobile.
- Initial distribution/testing: local Android debug APK installed on a real device.
- Game type: 2D, single-player arcade Pong adventure.
- Orientation: portrait-first unless a tested gameplay prototype demonstrates that landscape is materially better. Confirm before locking the final layout.
- Input: touch-friendly paddle control. Keep input handling abstract so alternative controls can be added without rewriting gameplay.

## Engine and language
- Engine: Godot 4.x stable release.
- Language: GDScript.
- Rendering: 2D.
- Use built-in Godot features first; avoid plugins and external dependencies unless justified.
- Record the exact Godot version used by the project and keep it consistent across development.

## Architecture principles
Keep systems modular and data-driven. Suggested responsibilities:
- Game flow: menu, world/level selection, match, pause, result.
- Match controller: serve, rally, score, round completion, restart.
- Player paddle: input-driven movement and bounds.
- AI paddle: configurable reaction, speed, prediction and error behaviour.
- Ball: movement, collision and speed management.
- Objective evaluator: per-level win conditions.
- Campaign/progression: world and level unlocks, completion records.
- Power-up manager: spawning, pickup, duration, stacking and cleanup.
- Theme presentation: world-specific palettes, backgrounds, UI and audio.
- Save system: local progression/settings persistence.

These are logical responsibilities, not a demand to create every script or scene immediately. Introduce only what the current approved stage needs.

## Mobile requirements
- Design menus and HUD for touch, safe areas and varied Android aspect ratios.
- Make paddle control responsive and forgiving; avoid requiring precise multi-touch.
- Keep text readable on small screens.
- Handle pause/resume, app backgrounding, and interrupted matches predictably.
- Target smooth performance on modest Android hardware.
- Avoid excessive particles, oversized textures, and unnecessary per-frame work.

## Visual direction
- Pixel-art arcade presentation.
- Use a consistent logical pixel scale and texture filtering policy.
- Keep gameplay objects high-contrast and readable against themed arenas.
- Theme changes must not obscure the ball, paddles, score, or active power-ups.

## Project structure
Use a clear Godot project layout, adapting only when implementation needs justify it. Suggested starting structure:
- project.godot
- scenes/
- scripts/
- assets/art/
- assets/audio/
- assets/ui/
- assets/fonts/
- data/
- tests/ or validation/
- docs/

Do not create placeholder folders or empty systems without a purpose.

## Testing and build workflow
- Run the project in the Godot editor or headless validation where appropriate.
- Test gameplay changes in an actual playable build.
- Export an Android debug APK for device testing once the Android export environment is configured.
- Report exact engine version, export settings, commands, test outcomes, and known issues.
- Do not claim real-device testing unless the APK was installed and tested on a physical Android device.
- Keep generated exports/build artifacts out of Git unless explicitly requested.

## Development constraints
- Implement the core Pong match before campaign breadth, power-ups, or elaborate effects.
- Keep gameplay parameters configurable for tuning.
- Use deterministic, reproducible test scenarios where practical.
- Do not introduce online multiplayer, accounts, ads, analytics, purchases, or other unrequested services.
- Major design and architecture changes require creator approval.

## Implemented Stage 4D & Stage 4E Systems

### Stage 4D — Campaign Objectives & Challenge Evaluation
- `CampaignObjectiveData` (`scripts/campaign/campaign_objective_data.gd`): Serializable objective resource covering `STANDARD_VICTORY`, `CLEAN_VICTORY`, `TIMED_VICTORY`, `COMEBACK_VICTORY`, `PERFORMANCE_VICTORY`, and optional `bonus_objective` metadata.
- `CampaignObjectiveEvaluator` (`scripts/campaign/campaign_objective_evaluator.gd`): Tracks active rally play time (ignoring serve countdowns, point pauses, and pause screens), score caps, comeback score thresholds, win margins, and optional bonus mastery without affecting Quick Match.

### Stage 4E — Data-Driven Power-Up Architecture
- `PowerUpData` (`scripts/powerups/power_up_data.gd`): Resource configuration for effect ID, type, target scope (`SELF`, `OPPONENT`, `BALL`), duration, multiplier, special modifiers, opposing IDs, stack policy, spawn weight, and color tokens.
- `PowerUpCatalog` (`scripts/powerups/power_up_catalog.gd`): Defines the 7 core power-ups (`paddle_expansion` +40%, `paddle_reduction` -30%, `paddle_boost` +35%, `speed_boost` +28%, `slow_ball` -24%, `energy_shield` 1-hit goal barrier, `energy_ball` plasma hit bonus).
- `PowerUpEffect` (`scripts/powerups/power_up_effect.gd`): Runtime state tracker for remaining duration, charges, refresh behavior, and HUD summaries.
- `PowerUpPickup` (`scripts/powerups/power_up_pickup.gd`): `Area2D` arena pickup with deterministic ball-overlap detection, geometric procedural glyphs, collection burst animation, and `reduced_effects` support.
- `PowerUpManager` (`scripts/powerups/power_up_manager.gd`): Orchestrates symmetric mid-arena spawning (`center.x ± 46px`, clear of paddles and walls), active effect timers, opposing-effect cancellation, no-compounding refresh rules, 1-hit `energy_shield` goal deflection, non-destructive `PlayerPaddle`/`AIPaddle`/`Ball` multipliers, and full cleanup on pause/restart/match end.
- **Mode Isolation & Boss Preservation**: Quick Match keeps `PowerUpManager` disabled (`{"enabled": false}`). Campaign levels opt in selectively via `CampaignLevelData.powerup_config`; World 1 Levels 1, 2, 4, and Level 10 (`THE XENO OVERLORD`) preserve their default power-up-free balance.

### Stage 4F-1 — Boss Foundation Architecture + XENO-ORB Vertical Slice
- **Core Resources & Catalog**:
  - `BossAbilityData` (`scripts/boss/boss_ability_data.gd`): Data-driven ability config defining 4 shared categories (`BALL_MODIFIER`, `ZONE_TERRAIN`, `PADDLE_DEBUFF`, `ENVIRONMENTAL`), 5-stage timings (`telegraph_duration`, `cast_duration`, `active_duration`, `cooldown_duration`), overlap rules, counterplay rules, and future power-up interaction hooks (`NONE`, `DENIAL`, `CORRUPTION`, `WEAKNESS`).
  - `BossData` (`scripts/boss/boss_data.gd`): Reusable boss entity definition covering `boss_id`, `display_name`, `subtitle`, `visual_profile`, score-driven `phases`, and `abilities`.
  - `BossCatalog` (`scripts/boss/boss_catalog.gd`): Defines World 1 Level 10 boss `xeno_orb` (`XENO-ORB`, `THE XENO OVERLORD`) with 2 encounter phases and signature `ZONE_TERRAIN` ability `spore_cloud`.
- **Execution & Zone Presentation**:
  - `BossAbilityRuntime` (`scripts/boss/boss_ability_runtime.gd`): Deterministic 5-stage state machine (`IDLE -> TELEGRAPH -> CAST -> ACTIVE -> COOLDOWN -> IDLE`) with counter dispersal progress tracking.
  - `BossZoneEffect` (`scripts/boss/boss_zone_effect.gd`): Pooled-particle Zone/Terrain renderer enforcing clear telegraph brackets/countdown prior to active hazard deployment and respecting `reduced_effects`.
  - `BossManager` (`scripts/boss/boss_manager.gd`): Centralized encounter lifecycle coordinator owned under `Arena/BossManager` (`pong_match.tscn`), managing phase transitions, fair lane-rotating `Rect2` placement (`>= 44px` from paddles), real player-return counter dispersal, pause/restart/termination cleanup, and `PowerUpManager` weakness/denial/corruption query hooks.
- **XENO-ORB Vertical Slice & Isolation**:
  - `w1_l10` links `boss_id = "xeno_orb"` while keeping `target_score = 7`, `ai_max_speed = 256.0`, `ball_starting_speed = 256.0`, `BOSS DUEL` + optional win-by-2 bonus, and `powerup_config.enabled = false`.
  - `AIPaddle` renders XENO-ORB's layered bio-aura, 6 animated tentacles, and pulsing eye without changing `CollisionShape2D` or AI paddle physics.
  - Quick Match and non-boss levels disable `BossManager`, hide `%BossStatusLabel`, and leave `AIPaddle` in standard visual mode.

### Stage 4F-2 — Reusable Ball Modifier Architecture + VOLTBERUS (`electric_rail`)
- **Ball Modifier Architecture (`BossBallModifierEffect` + `BossManager` + `BossAbilityRuntime`)**:
  - Uses `BossAbilityData.AbilityCategory.BALL_MODIFIER` and the shared five-stage `BossAbilityRuntime` state machine (`IDLE -> TELEGRAPH -> CAST -> ACTIVE -> COOLDOWN -> IDLE`), with zero boss-specific gameplay controllers or hardcoded boss ID checks in execution logic.
  - `BossBallModifierEffect` (`scripts/boss/boss_ball_modifier_effect.gd`) renders data-driven Telegraph, Cast, and Active non-blocking crossing planes/gates (`activation_mode: "crossing_gate"`) and respects `reduced_effects`. Immediate-apply Ball Modifiers are also supported via `activation_mode: "immediate"`.
  - `BossAbilityRuntime.begin_modifier_buff_window(duration_sec)` reuses the single runtime `state_timer` for post-crossing timed ball buffs (`modifier_buff_active = true`), preserving overlap rules and pause/resume freeze semantics without introducing a conflicting second timer system.
- **Modifier Composition, Safe Speed Ceiling, & Restoration (`Ball`)**:
  - `Ball` maintains three independent, composable speed channels: Power-Ups (`_speed_multiplier`), Boss Zone/Terrain (`_boss_zone_speed_multiplier`), and Boss Ball Modifiers (`_boss_ball_speed_multiplier`).
  - Effective speed computes `_current_speed * _speed_multiplier * _boss_zone_speed_multiplier * _boss_ball_speed_multiplier`, capped cleanly by `get_effective_speed_ceiling()` = `min(max_speed * max(_speed_multiplier, 1.0) * max(_boss_ball_speed_multiplier, 1.0), max_speed * BOSS_SPEED_CEILING_MULTIPLIER)` (`BOSS_SPEED_CEILING_MULTIPLIER = 2.25`, `945.0` px/s at default `max_speed = 420.0`). This ensures Voltberus's `2.0x` Electric Rail boost (`512.0` px/s at `starting_speed = 256.0`) applies accurately without silent clipping at `420.0` while guaranteeing a bounded physics safety ceiling (`is_boss_ball_speed_ceiling_reached()`).
  - Velocity (`_direction * get_effective_speed()`) is synchronized on every channel update, and `_current_speed` is never permanently mutated. Transient ball modifiers and electric trails clear deterministically on buff expiration, grounded discharge counter, `reset_to_center()`, match restart, and `terminate_encounter()`.
- **Anti-Tunneling Rail Crossing Detection**:
  - `BossManager` tracks `_prev_ball_pos` (falling back to `Ball.get_previous_position()`) and calls `BossBallModifierEffect.check_segment_crossing(seg_start, curr_pos, ball_radius)` across `[min_y - r, max_y + r]` for bidirectional (`+X` and `-X`) plane crossing plus direct overlap fallback. Consumed gates (`consume_on_cross: true`) despawn immediately upon activation to prevent duplicate triggers.
- **Grounded-Return Counter**:
  - `BossManager.on_paddle_bounced(paddle_side)` evaluates player returns (`paddle_side < 0`) via `Ball.get_travel_angle_deg()`. If the rebound angle from horizontal is within `counter_params.max_grounded_angle_deg` (clamped `[4.0, 25.0]`, `12.0°` for `electric_rail`), the ball is marked grounded (`_ball.set_grounded_return(true)`). AI bounces, serves, shield deflections, and steep returns clear grounded status.
  - Crossing an active `grounded_return`-counterable rail with a grounded ball discharges and removes the rail immediately with zero speed boost, emits a cyan discharge burst and `"ELECTRIC RAIL DISCHARGED!"` HUD feedback, and puts `electric_rail` straight into `COOLDOWN` (`10.0s`).
- **VOLTBERUS Catalog Registration & Deferral (`BossCatalog`)**:
  - `BossCatalog` registers `voltberus` (`VOLTBERUS`, `THREE-HEADED ELECTRIC GUARDIAN`, `world_02` / `w2_l10`) with `electric_rail` (`0.7s` electric-yellow three-prong telegraph, `2.0x` boost for `3.5s`, `10.0s` cooldown, configurable `rel_x` / `rel_x_options`). World 2 campaign progression, Prong Surge, Phase 2, and Denial power-up mechanics remain deferred to Stages 4F-3 through 4F-6.
- **Defining Future Data-Driven Ball Modifiers**:
  - Add an ability entry to `BossCatalog` with `category = BossAbilityData.AbilityCategory.BALL_MODIFIER` and configure `effect_params`: `modifier_type`, `activation_mode` (`"crossing_gate"` or `"immediate"`), `placement_mode`, `rel_x` / `rel_x_options`, `rail_width`, `height_ratio`, `ball_speed_multiplier`, `effect_duration`, `consume_on_cross`, and palette colors (`primary_color`, `secondary_color`, `steel_color`, `spark_color`), plus `counter_type` (`"grounded_return"` or `"paddle_returns"`) and `counter_params`.

### Stage 4F-5A — World 2: THE POWER PLANT (Playable Foundation)
- **Campaign Registration & Honest Planned-Level Gating (`CampaignCatalog`, `CampaignManager`, `LevelSelect`, `Main`, `MatchHUD`)**:
  - `world_02` is active as `"The Power Plant"` (`theme_id = "the_power_plant"`, `placeholder = false`), unlocking only after clearing `w1_l10` while preserving all World 1 progression and `SAVE_VERSION = 1` save compatibility.
  - All 10 level identities (`COLD START` .. `VOLTBERUS — BOSS`) are registered. Level `w2_l01` (`COLD START`) introduces World 2 with rally acceleration enabled.
- **Reusable Rally-Speed Progression (`CampaignLevelData`, `Ball`, `MatchController`)**:
  - `CampaignLevelData.rally_acceleration_config` configures `enabled`, `start_delay_seconds`, `accel_per_second`, `max_multiplier`, `max_speed_cap`, and electric visual colors (`primary_color`, `secondary_color`).
  - `Ball` steps active rally time only during `_physics_process(delta)` when `_active == true`, scaling `_get_ramped_base_speed()` up to `max_speed_cap` without permanently mutating `_current_speed`. Composes cleanly with Power-Up (`_speed_multiplier`) and Boss (`_boss_zone_speed_multiplier`, `_boss_ball_speed_multiplier`) channels, freezes on `pause_match()`, resets on `score_point()`/`launch_serve()`/`reset_to_center()`/restart/match end, and renders a restrained electric trail & glow honoring `reduced_effects`. Quick Match and World 1 remain completely isolated (`enabled: false`).
- **World 2 Industrial Presentation (`WorldThemeCatalog`, `WorldThemeObjects`)**:
  - Defines 10 distinct Power Plant environment profiles (`w2_cold_start`..`w2_voltberus_chamber`) using the `"power_plant"` background mode and reusable industrial machinery primitives (`power_generators`, `power_conduits`, `tesla_coils`, `warning_beacons`, `voltberus_chamber`) behind dark steel courts with electric yellow & cyan accents.

### Stage 4F-5B — World 2: LIVE WIRE (Second Playable Level)
- **Level 2-2 Activation & Progression (`CampaignCatalog`)**:
  - `w2_l02` (`LIVE WIRE`) is activated (`placeholder = false`) against `WIRE SENTRY` on the `w2_live_wire` environment profile (`target_score = 5`, `difficulty = 5`), unlocking upon clearing `w2_l01` (`COLD START`).
  - `w2_l03` (`POWER SURGE`) through `w2_l10` (`VOLTBERUS — BOSS`) remain `is_placeholder = true`, marked `[PLANNED]`, and unselectable/unlaunchable.
- **Clean Victory & Curated Power-Up Introduction (`CampaignObjectiveEvaluator`, `PowerUpManager`)**:
  - Uses `CampaignObjectiveData.ObjectiveType.CLEAN_VICTORY` (`max_opponent_score = 3`), failing early if the AI reaches 4 points and awarding completion on a First-to-5 victory with `AI <= 3`.
  - Enables `PowerUpManager` (`spawn_probability = 0.42`, `spawn_cooldown = 8.0`, `max_simultaneous_pickups = 1`) restricted to `["speed_boost", "energy_ball", "energy_shield", "paddle_boost"]`, preserving existing lifecycle, stacking/refresh, pause freeze, and restart/match-end cleanup rules. Quick Match and World 1 remain unaffected.

### Stage 4F-5C — World 2: POWER SURGE (Third Playable Level)
- **Level 2-3 Activation & Progression (`CampaignCatalog`, `CampaignLevelData`)**:
  - `w2_l03` (`POWER SURGE`) is activated (`placeholder = false`) against `SURGE REGULATOR` on `w2_power_surge` (`target_score = 5`, `difficulty = 5`, `TIMED_VICTORY` 70s limit), unlocking upon clearing `w2_l02` (`LIVE WIRE`). Levels `w2_l04` (`CONDUIT BREAK`) through `w2_l10` (`VOLTBERUS — BOSS`) remain `is_placeholder = true` (`[PLANNED]`).
- **Power Grid Surge Environmental Mechanic (`EnvironmentHazardManager`, `Ball`)**:
  - `EnvironmentHazardManager` (`scripts/game/environment_hazard_manager.gd`) executes the data-driven 4-state cycle `NORMAL (8.0s initial) -> WARNING (1.5s) -> SURGE (2.5s) -> RECOVERY (7.0s) -> NORMAL -> WARNING...` strictly during `MatchState.PLAYING`, freezing across `READY_SERVE`, `POINT_SCORED`, and `PAUSED`, resetting cleanly on point transitions, match end, restart, and exit/Quick Match switches.
  - `Ball` adds an independent composable `_environment_speed_multiplier` channel (`set_environment_speed_multiplier()` / `reset_environment_modifier()`) that applies the idempotent `1.15x` Surge speed boost without compounding across cycles or clobbering Power-Up, Boss Zone, Boss Ball Modifier (`electric_rail`), or Rally Acceleration channels.
  - `WorldThemeRenderer` / `WorldThemeObjects` and `MatchHUD` (`%HazardStatusLabel` + toast banners) illuminate conduits, generators, and perimeter borders during `WARNING`/`SURGE` while honoring `reduced_effects` and keeping gameplay readability unobstructed.

### Stage 4F-5D — World 2: CONDUIT BREAK (Fourth Playable Level)
- **Level 2-4 Activation & Progression (`CampaignCatalog`, `CampaignLevelData`)**:
  - `w2_l04` (`CONDUIT BREAK`) is activated (`placeholder = false`) against `ARC BREAKER` on `w2_conduit_break` (`target_score = 5`, `difficulty = 6`, `STANDARD_VICTORY`), unlocking upon clearing `w2_l03` (`POWER SURGE`). Levels `w2_l05` (`STATIC CLING`) through `w2_l10` (`VOLTBERUS — BOSS`) remain `is_placeholder = true` (`[PLANNED]`).
- **Arc Discharge Spatial Hazard (`EnvironmentHazardManager`, `WorldThemeObjects`, `MatchHUD`)**:
  - `EnvironmentHazardManager` extends its data-driven 4-state lifecycle to support `"arc_discharge"` alongside `"power_grid_surge"`: `NORMAL (9.0s initial) -> WARNING (1.5s) -> ACTIVE (2.0s) -> RECOVERY (7.0s) -> NORMAL -> WARNING...`, advancing strictly during `MatchState.PLAYING` and freezing across `READY_SERVE`, `POINT_SCORED`, and `PAUSED`.
  - During `WARNING` and `ACTIVE`, `EnvironmentHazardManager` places an `88x116` discharge zone at midfield (`x = 180.0`, `zone_rel_x = 0.50`) alternating deterministically across cycles between the upper (`cy - 110.0 = 248.0`) and lower (`cy + 110.0 = 468.0`) broken conduits on `w2_conduit_break`, preserving full paddle and wall clearances.
  - Anti-tunneling segment-AABB crossing detection (`_segment_intersects_rect`) catches high-speed balls crossing the active zone and applies at most one deterministic vertical trajectory deflection per active cycle (`24° + 10° * |rel_y|`, clamped within `±50°`), preserving horizontal travel sign (`sign_x`) and effective ball speed while leaving all speed modifier channels untouched. Quick Match, World 1, and `POWER SURGE` remain completely isolated.

### Stage 4F-5E — World 2: STATIC CLING (Fifth Playable Level)
- **Level 2-5 Activation & Progression (`CampaignCatalog`, `CampaignLevelData`)**:
  - `w2_l05` (`STATIC CLING`) is activated (`placeholder = false`) against `MAGNETRON` on `w2_static_cling` (`target_score = 5`, `difficulty = 6`, `STANDARD_VICTORY`), unlocking upon clearing `w2_l04` (`CONDUIT BREAK`). Levels `w2_l06` (`OVERLOAD`) through `w2_l10` (`VOLTBERUS — BOSS`) remain `is_placeholder = true` (`[PLANNED]`).
- **Magnetic Field Attraction Hazard (`EnvironmentHazardManager`, `WorldThemeCatalog`, `WorldThemeObjects`, `MatchHUD`)**:
  - `EnvironmentHazardManager` supports `"magnetic_field"` on its data-driven 4-state cycle `NORMAL (8.0s initial) -> WARNING (1.5s) -> ACTIVE (3.0s) -> RECOVERY (6.5s) -> NORMAL -> WARNING...`, ticking strictly during `MatchState.PLAYING` and freezing across `READY_SERVE`, `POINT_SCORED`, and `PAUSED`.
  - During `WARNING` and `ACTIVE`, `EnvironmentHazardManager` alternates an electromagnetic pole deterministically between upper midfield (`cy - 96.0 = 262.0`) and lower midfield (`cy + 96.0 = 454.0`) at `x = 180.0` (`field_radius = 72.0px`), previewing the exact pole position and inward pull vectors during `WARNING`.
  - During `ACTIVE`, `_evaluate_magnetic_field(active_dt)` applies a continuous, `delta`-proportional vertical angle curve toward the pole only while the ball is inside the field radius (`max_turn_rate = 32°/s` modulated by radial and vertical proximity), preserving effective speed, preserving horizontal travel direction (`sign_x`), clamping total angular deviation per active cycle to `<= 18.0°`, and stopping cleanly without compounding upon field exit.
  - `w2_static_cling` renders a cyan-and-violet magnetic containment chamber (`WorldThemeObjects._draw_tesla_coils()` + `EnvironmentHazardManager._draw_magnetic_field()`), pre-allocated zero-allocation influence trail, `RECOVERY` coil recharge animation, `reduced_effects` fallbacks, and HUD messages (`FIELD STABLE`, `MAGNETIC WARNING`, `STATIC CLING ACTIVE`, `FIELD RECOVERING`). Quick Match, World 1, `POWER SURGE`, and `CONDUIT BREAK` remain isolated.

