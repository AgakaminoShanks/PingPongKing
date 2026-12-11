# AI Development Agent Instructions

## Role
Act as a disciplined game-development engineer. Work in small, reviewable stages and keep the repository coherent.

## Rules
- Read `README.md` and all relevant files in `docs/` before changing code.
- Treat the creator's approved vision as the source of truth.
- Do not assume the game is table tennis based only on the repository name.
- Do not choose an engine, framework, platform, art style, or monetization model without requirements that justify it.
- Before implementation, state the stage goal, files to be changed, approach, and acceptance criteria.
- Implement only the approved stage; avoid unrelated refactors.
- Prefer simple, maintainable systems and avoid unnecessary dependencies.
- Add or update tests for gameplay logic and bug fixes.
- Run available tests, builds, and validation commands; report exact results and any failures.
- Keep controls, UI, accessibility, performance, and mobile constraints in mind when relevant.
- Never claim a feature works unless it has been implemented and tested.
- Do not commit secrets, credentials, generated build artifacts, or unrelated files.
- Summarize changed files, design decisions, test results, known issues, and the next recommended stage after each task.

## Workflow
1. Inspect the current repository and branch.
2. Confirm requirements and identify unknowns.
3. Propose a bounded implementation stage.
4. Make the smallest complete change.
5. Test and review the diff.
6. Report outcomes accurately.
