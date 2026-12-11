# PingPongKing

A colourful pixel-art arcade Pong adventure for Android.

## The concept

Classic paddle-and-ball gameplay expanded into a single-player story campaign: 10 themed worlds, 10 levels per world, progressively challenging AI opponents, varied level objectives, and optional temporary power-ups and arena effects.

The game must remain simple to understand and satisfying to play. The core Pong match comes first; campaign systems, power-ups, and visual spectacle are layered on after the foundation is proven fun.

## Approved technology

- Platform: Android mobile first.
- Engine: Godot 4.x stable.
- Language: GDScript.
- Game type: 2D.
- Screen orientation: portrait-first proposal, to be validated with the first playable prototype.

## How we build

- Google AI Studio (Gemini) is the implementation workspace/agent.
- ChatGPT acts as game director, design partner, prompt writer, reviewer, and testing/planning partner.
- GitHub repository `AgakaminoShanks/PingPongKing` is the shared source of truth.
- Work proceeds one approved stage at a time. Each stage must be tested and reviewed before moving forward.

## Project status

- [x] Initial game vision documented.
- [x] Initial game design draft documented.
- [x] Staged development roadmap created.
- [x] Android selected as first target.
- [x] Godot 4 and GDScript selected.
- [x] Google AI Studio confirmed as implementation workspace.
- [ ] Stage 1: runnable Godot project and Android build workflow.
- [ ] Stage 2: playable core Pong prototype.

## Documentation

- [Game Vision](docs/GAME_VISION.md)
- [Game Design Document](docs/GAME_DESIGN_DOCUMENT.md)
- [Technical Design](docs/TECHNICAL_DESIGN.md)
- [Development Roadmap](docs/ROADMAP.md)
- [AI Agent Instructions](docs/AI_AGENT_INSTRUCTIONS.md)

## Proposed campaign

10 worlds × 10 levels = 100 levels. Current theme proposals include Halloween, beach, frozen/Yeti, neon city, jungle, desert, space, candy, volcano, and a final King's Arena. Themes remain open for creator review.

## Development principle

Build one stage at a time. Test the playable game frequently, tune the feel, and only then expand. Do not build all campaign content before the core match is enjoyable.
