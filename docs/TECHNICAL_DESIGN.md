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
