# Implementation Plan: Debt paydown: CI checks on PRs, final app icon, volcano crater soften

**Track ID:** 20261214-debt-paydown
**Spec:** [spec.md](./spec.md)
**Workflow:** [workflow.md](../../workflow.md)

## Overview

Single-phase chore. T1 adds the CI workflow and proves it on this track's PR; T2 replaces the icon; T3 softens the crater disc and records before/after evidence. Verification per phase is the workflow `verify_phase` chain (exact commands in workflow.md) plus the manifest gate (this phase touches assets).

## Phase 1: Pay down debt

### Tasks

- [ ] **T1:** Add `.github/workflows/verify.yml`: triggers on `pull_request` and `push` to `main`; pinned Godot 4.7.2.stable.mono + gd-tools 0.10.0; steps lint → format check → tests with coverage ≥80 → headless import → manifest gate. Include an export step only if template install proves reliable; otherwise comment the exclusion + reason. No secrets. Evidence: workflow file + (at PR time) the green check on this track's PR (AC-1).
- [ ] **T2:** Replace placeholder `icon.svg` with the final original hand-authored chunky dino icon; confirm `project.godot` references it and the export succeeds (AC-2).
- [ ] **T3:** Soften the volcano crater disc (material/color only in hub decoration); capture before/after hub screenshots into verification evidence (AC-3); run the full chain (AC-4).

### Manual verification

- **AC-1 (PR check):** after the PR opens, confirm the CI check ran FR-1's steps and is green; record the run in `verification/phase-1.md`. If CI fails for environment reasons, fix the workflow setup (pins/cache/paths), not the product code.
- **AC-3 (visual):** before/after screenshots compared — crater softened, framing unchanged.

## Phase verification sequence

Meta: for the phase/final gate, run `conductor-workflow`'s `verify_phase` commands exactly as written in workflow.md, plus the manifest gate `godot --headless --path . -s tools/manifest_verify.gd` (this phase touches assets). Record output in `verification/phase-1.md`; per-task evidence is described in the task list above.
