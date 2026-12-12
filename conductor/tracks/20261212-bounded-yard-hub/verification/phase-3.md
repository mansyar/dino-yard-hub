# Phase 3 Verification — Dad+son gamepad playtest (HUMAN GATE)

- Track: 20261212-bounded-yard-hub — Bounded yard hub: stick + one-button T. rex, station doors/word signs, locked future doors
- Phase: 3 — Dad+son gamepad playtest resolution
- Date: 2026-12-12
- Branch: t3/bounded-yard-hub
- Base commit: 1b27a77 (Phase 2 conductor state commit; Phase 2 checkpoint 58e9966)
- Result: **pending-human-gate** — NOT verified. No verdict is recorded here and none may be inferred.

## Why this gate exists

AC-8 (FR-8) is explicitly human-only: "Phase 3 closes only on a recorded
dad+son verdict." The plan marks P3.T1 as `(human)`. An automated agent cannot
playtest gamepad feel, sign legibility at desk distance, or a child's
comprehension, and must never invent a verdict.

## What the human must do

Run the built game (`builds/dino-yard-hub.exe`, or the project in the Godot
editor) with a real gamepad on Windows, dad + son together, and record a
verdict against each item below. Note anything that needs fixing by evidence
(screenshot/video path or written description) rather than a bare pass/fail.

| # | Check (AC-8) | Verdict / evidence | Status |
|---|---|---|---|
| 1 | Child steers with the left stick | _to record_ | pending |
| 2 | Screen-fixed directions are intuitive (up = up on screen) | _to record_ | pending |
| 3 | Comfortable speed; no seasickness | _to record_ | pending |
| 4 | Child finds a door, sign words legible at desk distance | _to record_ | pending |
| 5 | Steady highlight reads (no strobe) | _to record_ | pending |
| 6 | Button press wiggles the door; door stays locked | _to record_ | pending |
| 7 | Child's own paraphrase of how to move/act recorded verbatim | _to record verbatim_ | pending |

## Resolution rules once the verdict is recorded

- All checks pass → Phase 3 verified; proceed to integrated verification,
  doc-sync, review, PR.
- Any check fails → record the failing item and evidence here; fixes are made
  as a Phase 3 fix round (attempts ≤ 2), re-verified by the exact chain, then
  the failed check is re-playtested by the human before Phase 3 closes.
- The playtest might also surface an out-of-scope need (e.g. volume, signing
  legibility font size). Record it here as an observation; do not silently
  expand this track's scope.

## Evidence paths

- This file: `conductor/tracks/20261212-bounded-yard-hub/verification/phase-3.md`
- Playtest artifacts (screenshots/video/notes), if captured: to be added by the human
