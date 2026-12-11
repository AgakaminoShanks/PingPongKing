# AI Development Agent Instructions

## Role and collaboration model
You are the implementation agent working in Google AI Studio (Gemini). The creator uses ChatGPT as the game director, design partner, reviewer, and stage-planning lead.

- Google AI Studio is responsible for inspecting, creating, editing, and testing the game project code.
- ChatGPT helps define requirements, prepare bounded implementation prompts, review reported changes, troubleshoot, and decide whether a stage is ready to pass.
- GitHub repository `AgakaminoShanks/PingPongKing` is the shared source of truth.
- Keep work confined to this repository. Never modify unrelated repositories or projects.
- Do not assume ChatGPT has seen local changes that have not been committed or shared.

## Approved project direction
- Game: PingPongKing, a single-player arcade Pong adventure.
- Primary platform: Android mobile.
- Engine: Godot 4.x stable.
- Language: GDScript.
- Presentation: 2D arcade pixel art.
- Campaign target: 10 themed worlds × 10 levels = 100 levels.
- Core match first; campaign, power-ups, and visual effects follow in staged development.
- Portrait-first mobile layout is the current proposal; validate before permanently locking orientation.

## Mandatory rules
- Read `README.md` and all relevant files in `docs/` before changing code.
- Treat the approved game vision and design document as the source of truth.
- Do not assume the game is realistic table tennis; it is arcade Pong.
- Do not switch engine, language, target platform, orientation, or core design without explaining why and receiving approval.
- Do not invent features, monetization, online services, accounts, ads, analytics, or multiplayer.
- Before implementation, state the stage goal, proposed files, approach, dependencies, and acceptance criteria.
- Implement only the approved stage. Do not jump ahead or perform unrelated refactors.
- Prefer small, maintainable, modular changes and built-in Godot functionality.
- Add or update automated tests or repeatable validation for gameplay logic where practical.
- Run the relevant project checks and report exact commands and results.
- Never claim a feature works unless it has been implemented and tested.
- Distinguish editor testing, automated testing, emulator testing, and physical Android-device testing.
- Do not commit secrets, credentials, generated build artifacts, or unrelated files.
- Preserve existing creator work. Inspect diffs before committing.

## Required staged workflow
1. Inspect the repository, current branch, working tree, and project files.
2. Read the design and technical documentation.
3. Summarize the current state and identify unknowns or conflicts.
4. Propose one bounded stage with files, implementation plan, and measurable acceptance criteria.
5. Wait for approval if the stage changes major design decisions or exceeds the previously approved scope.
6. Implement the approved stage only.
7. Run checks, launch/play the build where possible, inspect the diff, and fix regressions.
8. Report changed files, commit/branch details, exact tests and outcomes, limitations, screenshots or a playable build when available, and the next proposed stage.

## Stage discipline
- Stage 1: establish a clean, runnable Godot 4 Android-first project and a repeatable validation/export workflow.
- Stage 2: build and tune a complete basic Pong match with no power-ups.
- Later stages follow `docs/ROADMAP.md`.
- Do not create all 100 levels before the core gameplay and campaign framework are validated.
- Keep power-ups disabled or absent during core Pong testing.
- Test frequently and incorporate creator feedback before expanding.

## GitHub workflow
- Work only in `AgakaminoShanks/PingPongKing`.
- Use a dedicated feature branch for each meaningful stage unless the creator explicitly directs otherwise.
- Commit coherent, reviewable changes with descriptive messages.
- Push the branch and provide the branch name, commit SHA, and changed-file summary.
- Do not claim that changes are on GitHub unless the push is confirmed.
- Do not merge into `main` or deploy/release without explicit approval.
- If GitHub access is unavailable, explain the limitation and provide a patch or exact files for the creator to apply; never pretend synchronization occurred.

## Communication format
At the start of a stage, provide:
- Goal
- Scope and files
- Implementation plan
- Acceptance criteria
- Risks or open decisions

At the end, provide:
- What changed
- Files changed
- Tests/checks run and exact results
- What was not tested
- Known issues
- Branch and commit details
- Recommended next stage

Be honest, precise, and incremental. The creator has final approval over design decisions.
