# PingPongKing — Development Roadmap

> Status: Planning. Android-first. Implement and validate one stage at a time.

## Approved technical direction
- [x] Primary target: Android mobile.
- [x] Engine: Godot 4.x stable.
- [x] Language: GDScript.
- [x] Game type: 2D arcade Pong.
- [ ] Confirm final screen orientation after testing the first playable prototype.
- [ ] Validate Android export and physical-device test workflow.

## Development collaboration
- Google AI Studio (Gemini) is the implementation workspace/agent.
- ChatGPT acts as game director, requirements designer, reviewer, and testing/planning partner.
- GitHub `AgakaminoShanks/PingPongKing` is the shared source of truth.
- Each stage must have a bounded prompt, acceptance criteria, test evidence, and review before moving forward.

## Stage 0 — Vision and design alignment
- [x] Capture the creator's initial concept.
- [x] Establish arcade Pong, pixel-art, themed campaign direction.
- [x] Record the 10-world / 10-level campaign target.
- [x] Record initial power-up and AI ideas.
- [x] Confirm Android as the first target.
- [x] Confirm Godot 4 and GDScript.
- [ ] Review and approve the proposed theme list and campaign structure.
- [ ] Confirm final orientation and preferred touch-control behaviour through prototype testing.

**Exit criteria:** Initial game direction, engine, language, and first target platform are approved.

## Stage 1 — Technical foundation
- [ ] Create a clean, runnable Godot 4 project.
- [ ] Establish Android-compatible project settings and input abstraction.
- [ ] Establish scene, script, asset, audio, and validation conventions.
- [ ] Add a repeatable desktop run and Android debug-export workflow.
- [ ] Verify the project launches; document any Android SDK/export prerequisites.
- [ ] Connect work to the correct GitHub repository and stage branch.

**Exit criteria:** Project opens and runs reliably, and the Android build workflow is documented and validated as far as the available environment permits.

## Stage 2 — Core Pong prototype
- [ ] Player paddle movement.
- [ ] AI paddle movement.
- [ ] Ball movement and collision.
- [ ] Scoring and serve/reset.
- [ ] Win/loss and restart flow.
- [ ] Basic match UI.
- [ ] Tune speed, responsiveness, and match duration.

**Exit criteria:** A complete, enjoyable Pong match works with no power-ups or decorative effects and can be tested on Android.

## Stage 3 — AI and difficulty framework
- [ ] Configurable AI profiles.
- [ ] Reaction delay and movement limits.
- [ ] Prediction and positioning behaviours.
- [ ] Difficulty tuning and repeatable test scenarios.
- [ ] First level objective configuration.

**Exit criteria:** Several distinct, fair AI difficulties can be selected and tested.

## Stage 4 — Arcade presentation
- [ ] Pixel-art visual foundation.
- [ ] Paddle, ball, arena, and score presentation.
- [ ] Hit, score, serve, and result feedback.
- [ ] Audio and settings hooks.
- [ ] Responsive and readable HUD.

**Exit criteria:** Core match has a coherent arcade identity without compromising readability.

## Stage 5 — Campaign framework
- [ ] World/chapter data model.
- [ ] Ten-level chapter structure.
- [ ] Objective and completion evaluation.
- [ ] Unlock/progression persistence.
- [ ] Chapter finale / champion match support.
- [ ] World and level selection UI.

**Exit criteria:** A playable multi-level campaign can progress and save correctly.

## Stage 6 — Power-ups and arena effects
- [ ] Power-up spawn and pickup framework.
- [ ] Big paddle and small paddle effects.
- [ ] Slow paddle effect.
- [ ] Fast ball effect.
- [ ] Duration, reset, stacking, and fairness rules.
- [ ] Visual and audio feedback.
- [ ] Toggle modifiers for controlled testing.

**Exit criteria:** Power-ups are fun, understandable, balanced, and never break the core match.

## Stage 7 — Theme production
- [ ] Theme data and presentation pipeline.
- [ ] Theme-aware home screen.
- [ ] Build and validate each of the ten world themes.
- [ ] World-specific visual/audio identity.
- [ ] Chapter champions and special presentation.

**Exit criteria:** All planned worlds have distinct, cohesive presentation and can be selected/unlocked.

## Stage 8 — Content, polish, and QA
- [ ] Populate and tune 100 levels.
- [ ] Balance AI and objectives across chapters.
- [ ] Test saves, unlocks, pause/resume, and edge cases.
- [ ] Optimize performance and asset loading.
- [ ] Accessibility and settings review.
- [ ] Release build and final regression pass.

**Exit criteria:** Full campaign is stable, understandable, and ready for the agreed distribution target.

## Development discipline
- Do not skip ahead to mass content production before the core match is enjoyable.
- Keep each stage small, testable, and reviewable.
- Play the build after meaningful gameplay changes.
- Record bugs and design changes rather than silently patching around them.
- The creator has final approval over major design decisions.
