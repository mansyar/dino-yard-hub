# Track Specification: Debt paydown: CI checks on PRs, final app icon, volcano crater soften

**Track ID:** 20261214-debt-paydown
**Type:** chore
**Created:** 2026-12-14
**Status:** New
**Related:** RM-15 (parallel with RM-4 Program-a-Dino)

## Summary

Pay down the three standing debts from completed tracks: (1) no CI — PRs carry no automated checks; (2) placeholder `icon.svg`; (3) the volcano's warm crater disc, an accepted RM-3 playtest residual that reads as a flat warm blob. One small single-phase chore, run in parallel with RM-4.

## User Stories

- **US-1:** As the developer, I want every PR to run the verify chain automatically, so regressions (lint, format, tests, coverage, manifest) are caught without remembering to run checks locally.
- **US-2:** As the dad/shipper, I want a final app icon, so the exported exe no longer ships the Godot placeholder.
- **US-3:** As a player looking at the hub, I want the volcano crater softened, so the backdrop reads naturally instead of as a warm disc.

## Functional Requirements

- **FR-1 (CI):** A GitHub Actions workflow runs on `pull_request` and on `push` to `main`, pinned to Godot `4.7.2.stable.mono` and gd-tools `0.10.0` (matching the local toolchain and `.gdignore`/lockstep notes in tech-stack). Steps: `gd-tools lint`, `gd-tools format --check`, `gd-tools test --coverage --min 80`, headless import (`godot --headless --path . --import`), and the manifest gate (`godot --headless --path . -s tools/manifest_verify.gd`). An export step is included only if installing export templates in CI proves reliable within reasonable time; otherwise the exclusion and reason are recorded in the workflow comments and verification evidence. No secrets are required.
- **FR-2 (Icon):** Replace the placeholder `icon.svg` at the project root with a final, original, hand-authored SVG icon (chunky dino mark, consistent with the Fredoka/chunky style; no external assets, licence-clean). The Windows export must succeed with the new icon referenced by `project.godot`.
- **FR-3 (Crater soften):** Soften the volcano's warm crater disc in the hub decoration (material/color treatment only). No geometry, camera, placement, or gameplay/behavior changes.

## Non-Functional Requirements

- **NFR-1:** CI tool versions must match the pinned local versions exactly (Godot 4.7.2.stable.mono, gd-tools 0.10.0) so local and CI results agree.
- **NFR-2:** CI must pass on the unmodified codebase (the chain is green locally at base) and must fail if a covered check regresses.
- **NFR-3:** The icon is original work created for this project (no third-party assets), consistent with the project's asset-licence discipline.
- **NFR-4:** FR-3 is visual-only and screenshot-verified; it must not change framing, placements, or any tested behavior beyond decoration rendering.

## Acceptance Criteria

- [ ] **AC-1:** This track's PR shows a green CI check running FR-1's steps (lint, format, coverage-gated tests, import, manifest gate); the run URL/outcome is recorded in verification evidence.
- [ ] **AC-2:** `icon.svg` is the new final icon, `project.godot` references it, and the Windows export succeeds.
- [ ] **AC-3:** Before/after hub screenshots show the softened volcano crater; no other framing change.
- [ ] **AC-4:** The full local verify chain is green (lint, format check, tests ≥80% coverage, import, manifest gate, export with exe asserted).

## Out of Scope

- The two tall trees flanking the hub doors (accepted RM-3 playtest residuals; shared proof-yard placements stay untouched).
- Release/tag automation and export-in-CI if unreliable (FR-1 records the decision).
- Coverage-threshold changes; new tests beyond keeping the chain green after the icon/crater edits.
- RM-4 Program-a-Dino work (parallel track; no shared files expected — if a verify-chain file (e.g. `gd-tools.toml`) needs a change, stop and report rather than colliding).

## Dependencies

- None. Base `main` already contains RM-1–RM-3 (merged) and RM-15's roadmap row.
