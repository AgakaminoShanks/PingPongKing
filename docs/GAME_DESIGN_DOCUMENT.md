# PingPongKing — Game Design Document

> Status: Initial concept draft. Values and rules are provisional until tested.

## 1. Game format

- Genre: Arcade / Pong / single-player campaign.
- Presentation: Colourful pixel-art.
- Main mode: Story campaign.
- Campaign size target: 10 worlds × 10 levels = 100 levels.
- Future modes: To be considered after the core campaign is fun and stable.

## 2. Core gameplay

### Match objects
- Player paddle.
- AI opponent paddle.
- One ball.
- Two scoring zones / goals.
- Score display and match-state UI.

### Basic rules
1. Start a rally with a serve.
2. Player and AI move their paddles to return the ball.
3. If the ball passes a paddle, the opposing side earns a point.
4. Continue until the match's score target or level-specific condition is met.
5. Show a clear win/loss result and the level objective outcome.

The player should be able to understand the match immediately. Controls, scoring rules, serve behaviour, match length, and difficulty will be validated in the first prototype.

## 3. Controls

Target input is not decided yet. Design the input layer so the game can support the eventual target:
- Desktop: keyboard and/or mouse.
- Mobile: touch or drag.
- Controller: optional future support.

Avoid hard-coding gameplay to one input device before platform selection.

## 4. Campaign and chapters

Each world contains ten sequential levels. A level defines:
- Opponent and AI behaviour profile.
- Match rules and score target.
- Completion objective.
- Optional modifiers or arena effects.
- Rewards and unlock conditions (to be designed).

### Objective variety
Potential objectives include:
- Win a standard match.
- Win while allowing no more than a set number of opponent points.
- Win within a time limit.
- Reach a rally or return target.
- Win under a temporary arena modifier.
- Complete a match with restricted power-up use.
- Defeat a specialist opponent.
- Complete the chapter champion match.

Objectives must be clear before the match starts and measurable by the game.

### Chapter finale
The tenth level of each world is proposed as a champion/boss-style match. The opponent can have a distinct visual identity and a recognisable play style. Special rules must remain fair and understandable.

## 5. Proposed world themes

Working theme list, open for revision:
1. Haunted Hollow — Halloween.
2. Tropical Splash — beach.
3. Yeti's Frozen Peak — ice and snow.
4. Neon City — futuristic neon.
5. Wildwood — jungle.
6. Sunscorched Kingdom — desert.
7. Cosmic Clash — space.
8. Sugar Rush — candy.
9. Inferno — volcano and lava.
10. King's Arena — championship.

Each world can provide its own:
- Home/menu background treatment.
- Arena background and decorative elements.
- Palette and environmental animation.
- Music and sound identity.
- Paddle/ball cosmetics or visual effects.
- Chapter-specific visual moments.

Gameplay-affecting theme mechanics are optional and must not be assumed for every world.

## 6. Power-ups and match modifiers

### Initial candidate effects
| Effect | Intended behaviour | Design question |
|---|---|---|
| Big Paddle | Temporarily increases a paddle's height | Player-only, AI-only, or either? |
| Small Paddle | Temporarily decreases a paddle's height | Can it affect the player and AI? |
| Slow Paddle | Temporarily reduces paddle movement speed | Does it affect one side or both? |
| Fast Ball | Temporarily increases ball speed | How is a fair speed cap enforced? |

### Power-up design rules
- Spawn locations and timing must be readable and fair.
- Use clear pixel-art icons and short labels.
- Effects need visible start/end feedback.
- Temporary effects need defined duration and safe reset behaviour.
- Stacking and conflicting effects must be explicitly defined.
- The ball must remain trackable at all times.
- Provide a way to test matches with power-ups disabled.
- Randomness should add variety, not decide the match by itself.

The initial prototype should establish fun core Pong before introducing random modifiers.

## 7. AI opponent progression

AI opponents should grow more challenging across worlds and levels. Difficulty can be tuned using:
- Reaction delay.
- Paddle movement speed and acceleration.
- Prediction accuracy and prediction horizon.
- Positioning and recovery behaviour.
- Error / imperfection tuning.
- Special tendencies for named chapter champions.

Difficulty must be fair and tested. Avoid perfect tracking, impossible movement, or arbitrary cheating. AI profiles should be configurable rather than embedded as one-off logic in each level.

## 8. Home screen and navigation

The home screen should be colourful and reflect the currently selected/unlocked world. Its theme should change with chapter selection or campaign progress.

Likely screens:
- Main menu.
- World / chapter selection.
- Level selection or chapter map.
- Match HUD.
- Pause menu.
- Level result / rewards.
- Settings.

Exact layout, transitions, and navigation are to be prototyped.

## 9. Visual effects and feedback

Potential effects:
- Paddle hit flash or short impact animation.
- Ball trail or speed cue.
- Score celebration.
- Power-up spawn and collection animation.
- Chapter-specific background ambience.
- Win/loss and champion introduction effects.

Effects should be optional/configurable where performance or accessibility requires it. Keep important gameplay objects visually dominant.

## 10. Difficulty curve

Difficulty should rise across the ten worlds, but progression should be gradual within each world. Each new chapter may introduce a new visual identity, a stronger AI profile, and one carefully introduced challenge variation.

The player should have time to learn a mechanic before the game tests mastery of it.

## 11. Open design questions

Resolve through discussion and playable tests:
- Target platform: desktop, mobile, web, or more than one?
- Preferred engine and development workflow?
- Portrait or landscape orientation?
- Exact paddle control and movement boundaries?
- Match score target and serve rules?
- Does the player face one AI at a time?
- Are power-ups collectible by either side?
- Which power-ups are positive, negative, or neutral?
- Can effects stack, and how long do they last?
- How are levels, stars, rewards, and replays handled?
- What is the story connecting the ten worlds?
- Which themes and names should be retained?
- Is multiplayer a future goal?

## 12. Quality bar

A successful first playable version must:
- Feel responsive.
- Have consistent, predictable collision behaviour.
- Keep the ball visible and readable.
- Provide a competent but beatable AI.
- Make scoring and match outcomes obvious.
- Run reliably at the target frame rate.
