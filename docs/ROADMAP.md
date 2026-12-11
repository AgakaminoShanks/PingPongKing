# PingPongKing — Development Roadmap

> Status: Planning. Build and validate one stage at a time.

## Stage 0 — Vision and design alignment
- [x] Capture the creator's initial concept.
- [x] Establish arcade Pong, pixel-art, themed campaign direction.
- [x] Record the 10-world / 10-level campaign target.
- [x] Record initial power-up and AI ideas.
- [ ] Confirm platform, orientation, and input.
- [ ] Review and approve the proposed theme list and campaign structure.

**Exit criteria:** Creator approves the initial design direction and target platform.

## Stage 1 — Technical foundation
- [ ] Select engine and supported target platform based on requirements.
- [ ] Create a clean, runnable project.
- [ ] Establish scene/screen structure and input abstraction.
- [ ] Establish asset, audio, and test conventions.
- [ ] Add a repeatable build/run workflow.

**Exit criteria:** Project launches reliably and can be tested on the target platform.

## Stage 2 — Core Pong prototype
- [ ] Player paddle movement.
- [ ] AI paddle movement.
- [ ] Ball movement and collision.
- [ ] Scoring and serve/reset.
- [ ] Win/loss and restart flow.
- [ ] Basic match UI.
- [ ] Tune speed, responsiveness, and match duration.

**Exit criteria:** A complete, enjoyable Pong match works with no power-ups or decorative effects.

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
