# Program-a-Dino core loop: step cards/slots, GO run (glow + follow camera), turns/jump, silly-bump debug, handmade lessons — Specification

> Requirements are stable. Once an `FR`, `NFR`, or `AC` ID is approved, do not
> renumber it. If a requirement is removed, mark it `Withdrawn` instead of
> deleting it.

## Overview

The PROGRAM door in the bounded-yard hub (RM-3) becomes enterable and leads to the Program-a-Dino station: a bigger planning area with a visible 3D tile path from start to egg. The child builds a route by cycling step cards (WALK, TURN LEFT, TURN RIGHT, JUMP) into slots with stick + one button, presses GO, and watches the T. rex execute the route with the active card glowing and a gentle follow camera. Reaching the egg celebrates and unlocks the next of three handmade lessons; a wrong step ends in a silly bonk instead of failure, and the child edits the offending card and retries.

## Problem / Motivation

The hub's PROGRAM door is locked: the v1 centrepiece — Program-a-Dino, the station that teaches sequences — does not exist yet, so the child can only walk around doors. Product risk #2 (3D turns/orientation reading from an angled camera) is also still unretired. Without this track there is no core loop to playtest, and downstream tracks (adaptive hunts RM-5, nest persistence RM-6, audio RM-9) have nothing to build on.

## Goals & Success Metrics

- **Goal:** A 4-year-old, after a Dad demo, can plan and run routes in three handmade lessons, debug a silly bump by editing a card, and explain his plan — using only stick + one button.
- **Metric:** Dad+son playtest verdict (AC-8): child completes the turn lesson, turns read correctly from the angled camera, and his own paraphrase is recorded verbatim. Executor behaviour is proven by headless tests.

## Scope

### In Scope

- PROGRAM door enterable from the hub; RETURN sign exits the station to the hub at any time.
- Station scene with a visible 3D tile path per lesson: start tile, path tiles, egg tile, and a log obstacle in lesson 3.
- Three handmade lessons with growing slot counts (3 / 4 / 5); reaching the egg unlocks the next lesson; unlocked lessons replayable.
- Card interaction: stick moves slot focus (steady highlight), button cycles WALK → TURN LEFT → TURN RIGHT → JUMP; fixed GO slot runs the route.
- GO run presentation: sequential execution (walk = 1 tile forward, turn = 90° in place, jump = 1 tile hop), active card glows while executing, gentle follow camera during the run only.
- Silly bump: wrong step stops the run with a gentle visual bonk; editing resumes; no fail state.
- Egg celebration (wiggle) on reaching the egg tile.
- Keyboard equivalents (arrows + Space) on the same actions, per hub precedent (dad/testing aid).

### Out of Scope

- Adaptive/endless egg-hunt routes (RM-5) — RM-4 ships handmade lessons only.
- Audio of any kind (bonk, clicks, narration, music) — RM-9.
- Persistence of unlocks/progress across sessions (nest/save) — RM-6; unlocks are in-session.
- Parent panel, sunset timer, other station doors opening.
- Free camera, scores, timers, fail states, quit-to-desktop from gamepad.

## Functional Requirements

| ID | Requirement | Priority |
| --- | --- | --- |
| FR-1 | Pressing the button at the hub's PROGRAM door enters the Program-a-Dino station; a RETURN sign in the station exits back to the hub at any time. | must |
| FR-2 | Each lesson defines a start tile + heading, visible path tiles, an egg tile, and (lesson 3) a log obstacle; the whole path is visible in a fixed wide planning view. | must |
| FR-3 | Lessons have 3 / 4 / 5 card slots showing word-sign + icon cards (WALK, TURN LEFT, TURN RIGHT, JUMP), defaulting to WALK. | must |
| FR-4 | Stick directions move slot focus with a steady highlight; the button cycles the focused card through the four types (wrapping); a fixed GO slot runs the route when the button is pressed on it. | must |
| FR-5 | GO executes the cards in sequence: WALK moves one tile forward, TURN rotates 90° in place, JUMP hops one tile forward; the active card glows while its step executes; a gentle follow camera is active during the run only and the planning view returns afterwards. | must |
| FR-6 | A step that would leave the path, hit the log without jumping, or otherwise miss the route ends the run with a gentle visual bonk; the run stops, editing resumes, and no fail/score/timer state occurs. | must |
| FR-7 | Entering the egg tile ends the run in a celebration (egg wiggle); the next lesson unlocks; completed lessons remain replayable. | must |
| FR-8 | Lesson signs (1 / 2 / 3) in the station select any unlocked lesson; switching resets the dino to start and cards to defaults. | must |
| FR-9 | Keyboard equivalents (arrow keys + Space) drive focus, cycling, GO, lesson signs, and RETURN identically to the gamepad. | must |

## Non-Functional Requirements

| ID | Requirement |
| --- | --- |
| NFR-1 | All new production GDScript counts toward the workflow coverage gate (≥80% lines) in `gd-tools.toml`. |
| NFR-2 | Polyfork-first assets: egg/log props come from manifested kit assets loaded via the placements pipeline; no downloads without a verifiable licence recorded in the manifest; authored geometry is limited to tiles/cards/signs and any recorded deviation. |
| NFR-3 | Child input is stick + one button only; card words and icons are legible at desk distance; highlights never strobe. |
| NFR-4 | Lesson data and the route executor are deterministic and unit-testable headless without rendering. |
| NFR-5 | No fail states, scores, pressure timers, or gamepad quit anywhere in the station. |

## Acceptance Criteria

| ID | Criterion | Verifies |
| --- | --- | --- |
| AC-1 | Button press at the PROGRAM door enters the station; RETURN sign returns to the hub. | FR-1 |
| AC-2 | In the planning view the whole tile path, start, egg, and (lesson 3) log are visible and legible. | FR-2 |
| AC-3 | Stick moves focus across slots and GO (wrapping); button cycles each card through WALK → TURN LEFT → TURN RIGHT → JUMP (wrapping); input during a run is ignored. | FR-3, FR-4 |
| AC-4 | GO executes walk/turn/jump with correct tile outcomes per executor tests; the executing card glows. | FR-5 |
| AC-5 | A wrong step produces the bonk, stops the run, and returns control to editing with no fail state. | FR-6 |
| AC-6 | Reaching the egg triggers the celebration and unlocks the next lesson; unlocked lessons can be replayed via lesson signs. | FR-7, FR-8 |
| AC-7 | The follow camera is active only during a run; the fixed wide planning view is restored afterwards. | FR-5 |
| AC-8 | Dad+son playtest (human gate): after a demo the child completes the turn lesson (lesson 2), turns read correctly from the angled camera, and the child's paraphrase of how to play is recorded verbatim in the Phase 3 evidence. | FR-4, FR-5 |
| AC-9 | Keyboard equivalents perform focus/cycle/GO/sign actions identically to the gamepad. | FR-9 |
| AC-10 | Manifest gate passes, coverage ≥80%, and the full workflow verify chain is green at the phase head. | NFR-1, NFR-2 |

## Edge Cases

- The run stops the moment the egg tile is entered; any remaining cards are not executed.
- Cycling/focus input during a run is ignored (no queueing).
- GO with all-default WALK cards in a turn lesson bonks at the first wrong tile — the intended debug loop.
- JUMP with no obstacle ahead still hops exactly one tile forward.
- Turning in place never bonks; only tile-entry errors (off-path, log hit, boundary) bonk.
- Switching lessons mid-edit resets dino position/heading and card defaults.
- Focus wraps at both ends of the slot row; there is no dead-end focus state.

## Dependencies

- **Tracks:** `20261212-bounded-yard-hub` (complete; merged at `d9aaa25`, ancestor of the base branch).
- **External:** none. Kit assets are on disk; `POLYFORK_API_KEY` stays env-only if composed placements are needed (never committed).

## Open Questions & Assumptions

- **Assumption:** Lesson unlocks persist only within the session; cross-session save is RM-6.
- **Assumption:** No audio in this track (bonk/clicks/celebration are visual); audio production is RM-9.
- **Assumption:** Tile size derives from the measured T. rex scale (RM-2 identity mapping); the implementer measures and records it rather than guessing.
- **Assumption:** If turn legibility is ambiguous in stills, the implementer may add a heading cue (e.g. arrow/feet tint) and record the choice; the playtest (AC-8) is the arbiter.

## References

- `conductor/product.md` — Vision, Core flows, Scope (RM-4 delivered notes), Risks #2
- `conductor/archive/20261212-bounded-yard-hub/` — hub doors/interaction precedent
- `conductor/roadmap.md` — RM-4 row
