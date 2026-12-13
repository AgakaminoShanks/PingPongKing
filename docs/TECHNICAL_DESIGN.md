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


