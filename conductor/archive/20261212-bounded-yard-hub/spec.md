# Bounded yard hub: stick + one-button T. rex, station doors/word signs, locked future doors — Specification

> Requirements are stable. Once an `FR`, `NFR`, or `AC` ID is approved, do not
> renumber it. If a requirement is removed, mark it `Withdrawn` instead of
> deleting it.

## Overview

Turn the RM-2 proof yard into the game's playable hub: a bounded, fenced yard
the child explores by walking the T. rex with the left stick, with five
station doors (PROGRAM, TRUCKS, SPACE, FARM, DRIVE) whose one-word signs teach
where each activity lives. All five doors are present but locked in this
track — pressing the one button gives a gentle wiggle; the PROGRAM door
becomes enterable in RM-4. The hub scene becomes the project's main scene,
while the proof yard is retained unchanged as the asset-pipeline test scene.

## Problem / Motivation

There is no playable hub or child input path yet: the only scene is the RM-2
proof yard, which boots as the main scene purely for playtesting. RM-4
(Program-a-Dino) depends on a hub with stick/button input, a bounded yard the
child cannot get lost in, and station doors to enter. Without this foundation
the core loop has nowhere to live, and desk-distance gamepad feel remains
unproven — the earliest point at which ergonomics can still be corrected
cheaply.

## Goals & Success Metrics

- **Goal:** A bounded yard hub the child can walk around with stick + one
  button, read door signs, and bump locked doors — boots as the main scene of
  the exported build.
- **Metric:** Headless tests cover input actions, hub build, bounds clamp,
  movement/animation states, and door interaction; the full verify chain
  passes; a dad+son gamepad playtest verdict (desk distance) is recorded with
  screenshot evidence.

## Scope

### In Scope

- Input actions in `project.godot`: left stick move + one button as the child
  contract, with keyboard equivalents (WASD/arrows + Space/Enter) mapped to
  the same actions for dad testing.
- New hub scene (`scenes/hub.tscn`, hub/player scripts) that spawns the
  coloured T. rex (reusing the RM-2 vertex-colour material approach) and the
  Prehistoric Valley placements subset as scenery, framed by a fixed wide
  angled camera showing the whole yard.
- Bounded yard: a visible fence boundary with T. rex movement clamped inside
  the yard rectangle, including diagonals and corners.
- Movement: camera-relative stick direction, smooth turning toward heading,
  constant comfortable speed; Walk clip while moving, Idle when stopped.
- Five station doors along the far yard edge, each with a doorway prop and a
  one-word chunky Fredoka sign: PROGRAM, TRUCKS, SPACE, FARM, DRIVE.
- Door interaction: nearest door in range gets a steady highlight (never
  strobing); pressing the one button gives a soft wiggle. All doors stay
  locked in this track, including PROGRAM (enterable from RM-4).
- Hub becomes the main scene; `scenes/proof_yard.tscn` and its tests are
  retained unchanged.
- Dad+son gamepad playtest hard gate at the end: verdict + screenshot recorded
  as evidence.

### Out of Scope

- Entering any station; Program-a-Dino gameplay, step cards, GO runs
  (RM-4 — the PROGRAM door only wiggles here).
- Audio, voice narration, and music (RM-9).
- Save/nest/baby hatching (RM-6); sunset timer/ritual (RM-7); parent panel
  and keyboard-only settings (RM-8).
- Follow camera (an RM-4 GO-run feature; the hub camera is fixed here).
- Full composed Prehistoric Valley placements fetch (RM-2 shipped a
  hand-authored subset; the hub reuses what is on disk).
- CI workflow, final icon, and other hygiene items from the post-RM-2
  analysis.

## Functional Requirements

| ID | Requirement | Priority |
| --- | --- | --- |
| FR-1 | Input actions exist for stick move and one button (child contract), with keyboard equivalents on the same actions for dad testing; the gamepad has no quit path in the hub | must |
| FR-2 | The hub scene is the project main scene: it spawns the vertex-coloured T. rex and valley scenery under a fixed wide camera; the RM-2 proof yard scene and tests remain intact | must |
| FR-3 | The yard is bounded by a visible fence; T. rex movement is clamped inside the yard rectangle on every side, diagonal, and corner | must |
| FR-4 | Stick direction is camera-relative; the T. rex turns smoothly toward its heading, walks at a constant comfortable speed, plays Walk while moving and Idle while stopped | must |
| FR-5 | Five station doors stand at the yard edge with one-word Fredoka signs: PROGRAM, TRUCKS, SPACE, FARM, DRIVE | must |
| FR-6 | The nearest door in range shows a steady highlight; pressing the one button at a door gives a soft wiggle and the door stays locked (all five doors in this track) | must |
| FR-7 | The hub contains no timer, score, fail state, or quit path | must |
| FR-8 | A dad+son playtest verdict on gamepad feel at desk distance is recorded with screenshot evidence before the track completes | must |

## Non-Functional Requirements

| ID | Requirement |
| --- | --- |
| NFR-1 | GDScript only; Godot 4.7.2.stable.mono and gd-tools pins unchanged; all pre-existing tests still pass; coverage gate ≥80% on new production GDScript (`gd-tools.toml` carries `enabled=true, min_percent=80`) |
| NFR-2 | Automated criteria are covered by deterministic headless tests; the only non-automated criterion is the AC-8 gamepad-feel playtest (workflow manual exception) |
| NFR-3 | Child-safe presentation per product guidelines: steady highlight only (no strobe or flashing), no banned words on any sign, English one-word signs in Fredoka |
| NFR-4 | No secrets committed; `POLYFORK_API_KEY` is env-only if touched at all (none expected — hub reuses on-disk RM-2 assets) |

## Acceptance Criteria

| ID | Criterion | Verifies |
| --- | --- | --- |
| AC-1 | InputMap exposes move (stick axes + WASD/arrows) and interact (gamepad button + Space/Enter) actions; a headless test reads the actions back | FR-1 |
| AC-2 | `project.godot` main scene is the hub; a headless hub-build test spawns the T. rex with vertex-colour materials (`vertex_color_use_as_albedo`) plus scenery, and the proof-yard tests still pass | FR-2 |
| AC-3 | Bounds-clamp test: attempted movement out of the yard on all four sides, both diagonals, and corners leaves the T. rex inside the yard rectangle | FR-3 |
| AC-4 | Movement tests: stick vector maps to camera-relative heading, smooth turning converges to the heading, and the AnimationPlayer state is Walk while moving and Idle while stopped | FR-4 |
| AC-5 | Hub-build test finds exactly five doors whose signs read PROGRAM, TRUCKS, SPACE, FARM, DRIVE in Fredoka Label3D nodes | FR-5 |
| AC-6 | Interaction tests: proximity selects the nearest door in range, interact triggers the wiggle state, and no door opens in this track | FR-6 |
| AC-7 | No timer/score/fail/quit UI or logic exists in hub scripts or scenes, and no sign text contains a banned word | FR-7 |
| AC-8 | Dad+son gamepad playtest verdict recorded with a screenshot in the Phase 3 evidence | FR-8 |

## Edge Cases

- Stick input inside the deadzone (assumed 0.2) is ignored — no drift walking.
- Diagonal movement into a yard corner clamps on both axes; the T. rex never
  penetrates the fence visually.
- Two doors in range: the nearest wins; interact affects only the selected door.
- Repeated button presses restart/extend the wiggle harmlessly; no crash, no
  door opens.
- A missing animation clip (Walk/Idle) is a no-op following the RM-2 proof-yard
  precedent — movement logic still verified headlessly.
- Borderless fullscreen at desk distance: the fixed hub camera frames the whole
  yard without following.

## Dependencies

- **Tracks:** `20261212-retire-asset-risk` (RM-2) — complete and merged
  (`91f0e36` ancestor of `main`); provides the T. rex/Valley GLBs, manifests,
  placements loader, vertex-colour materials, and Walk/Idle clip wiring.
- **External:** none (`POLYFORK_API_KEY` not expected; a physical gamepad is
  needed only for the AC-8 human playtest).

## Open Questions & Assumptions

- **Assumption:** stick deadzone 0.2 (ignored below threshold).
- **Assumption:** doors line the far yard edge in a row; the yard rectangle is
  sized generously for the 7.7 m T. rex to turn comfortably inside.
- **Assumption:** walk speed is a constant tuned for comfort at desk distance;
  the AC-8 playtest may adjust the constant within this track.
- **Assumption:** keyboard equivalents are a dad/testing aid mapped to the same
  actions, not part of the child-facing input contract.
- **Assumption:** new hub scene and scripts are added alongside the proof yard;
  proof-yard code is not refactored in this track.

## References

- `conductor/product.md` — bounded hub, stick + one-button input, locked future doors, v1 = hub + Program-a-Dino
- `conductor/product-guidelines.md` — no strobe, steady highlight, banned words, Fredoka, desk-distance readability
- `conductor/tech-stack.md` — Godot 4.7.2.stable.mono, GDScript only, Polyfork manifest/placements pipeline
- `conductor/archive/20261212-retire-asset-risk/` — spike evidence: identity three.js→Godot mapping, vertex-colour fix (F4), Walk clip wiring, AC-9 playtest precedent
- `conductor/roadmap.md` — RM-3 (promoted by this track), RM-4 depends on RM-3
