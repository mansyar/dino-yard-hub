# Retire asset risk: Polyfork manifest/placements loader, coordinate conversion, T. rex scale + walk-cycle decision — Specification

> Requirements are stable. Once an `FR`, `NFR`, or `AC` ID is approved, do not
> renumber it. If a requirement is removed, mark it `Withdrawn` instead of
> deleting it.

## Overview

Retire the #1 product risk (asset pipeline incl. animation) before the hub is
built on top of it: fetch the Tyrannosaurus Rex GLB and the Prehistoric Valley
kit, author per-kit asset manifests from measured values, prove a GDScript
placements loader spawning the full kit into a proof scene with identity
three.js→Godot coordinate mapping, confirm the T. rex's real-metre scale, and
record a measured walk-cycle decision (rig clip vs procedural fallback). Fold
in the coverage-config debt from track `20261212-bootstrap-godot-project`
(S1): commit `min_percent=80`/`enabled=true` so the first production GDScript
produces a real coverage baseline.

## Problem / Motivation

Product risk #1 (conductor/product.md): GLB rig/animation support is unknown
and may need procedural walk cycles; real-metre scales vs tile/yard sizing are
unverified. Every later track (RM-3 hub, RM-4 Program-a-Dino) bets on these
assumptions. If GLB import, scale, or animation behaves unexpectedly, the cost
lands mid-gameplay instead of in a bounded spike. Separately, the coverage
gate currently reports no-data (`files: []`) with generated defaults
(`min_percent=0`); the first production code is the moment to make it real.

## Goals & Success Metrics

- **Goal:** Measured evidence for GLB import, scale, placements spawning, and
  T. rex animation, plus a working loader the hub track can build on.
- **Metric:** Manifest-verify hard gate passes; headless tests assert spawn
  counts/positions/scale within tolerance; real coverage ≥80% on new
  production GDScript; walk-cycle decision recorded with probe evidence and a
  dad+son playtest verdict on the walk look.

## Scope

### In Scope

- Fetch and commit the Tyrannosaurus Rex GLB (`tyrannosaurus-rex-adf79f`) and
  Prehistoric Valley kit GLBs/placements under `assets/polyfork/`.
- Author per-kit manifests (asset id, GLB path, measured real-metre size,
  tris, rig/animation notes, licence/credit line) per conductor/tech-stack.md.
- GDScript placements loader: placements JSON → spawned GLB instances in a
  proof scene (full kit placements), identity three.js y-up → Godot y-up
  mapping, proven by measured assertions.
- Headless probe of the T. rex GLB: measured AABB (~7.7 m catalogue size
  confirmed or corrected), rig bones, animation clips (names/lengths).
- Walk-cycle decision recorded from probe evidence; minimal procedural
  fallback implemented only if no usable walk clip exists.
- Repo manifest-verify tool script as a hard phase gate (ids resolve to
  files, measured sizes match manifest, credit lines present).
- Coverage fold-in: `gd-tools.toml` sets `min_percent=80`, `enabled=true`;
  all new production GDScript counts toward the 80% gate.
- Dad+son playtest verdict on the walk look, recorded as evidence (human
  milestone gate).

### Out of Scope

- Hub gameplay, station doors, movement/input actions (RM-3).
- Final yard layout or art direction; the proof scene is a test fixture.
- Animation polish beyond the walk-cycle decision proof.
- Audio, persistence/save, parent panel.
- CI setup.

## Functional Requirements

| ID | Requirement | Priority |
| --- | --- | --- |
| FR-1 | Per-kit manifests authored for T. rex + Prehistoric Valley assets: id, GLB path, measured real-metre size, tris, rig/animation notes, licence/credit line. | must |
| FR-2 | GLB assets fetched and committed under `assets/polyfork/`; every manifest path resolves to a file on disk. | must |
| FR-3 | A GDScript loader spawns a placements JSON (full Prehistoric Valley kit) plus the T. rex into a proof scene. | must |
| FR-4 | Coordinate mapping is identity (three.js y-up meters → Godot y-up meters); correctness proven by measured position/scale assertions within tolerance. | must |
| FR-5 | T. rex real scale confirmed by measured AABB against the manifest/catalogue ~7.7 m. | must |
| FR-6 | Rig/clip probe records T. rex bones and clips; the walk-cycle decision is recorded with evidence; a minimal procedural fallback exists only if no usable clip is found. | must |
| FR-7 | Manifest-verify tool script hard gate: every manifest id resolves, measured sizes match manifest values, licence/credit lines present. | must |
| FR-8 | `gd-tools.toml` commits `min_percent=80` and `enabled=true`; the 80% gate applies to all new production GDScript with real (non-empty) coverage data. | must |
| FR-9 | Dad+son playtest verdict on the walk look is recorded in phase evidence (human milestone gate). | must |

## Non-Functional Requirements

| ID | Requirement |
| --- | --- |
| NFR-1 | No secrets committed; `POLYFORK_API_KEY` (if needed) is read from the environment only, never written to the repo. |
| NFR-2 | GDScript only; pinned Godot 4.7.2.mono / gd-tools 0.10.0 unchanged; no new dependencies. |
| NFR-3 | The configured verify chain passes every phase, including real coverage ≥80% on new code; no coverage figure is fabricated (no-data is recorded partial, never verified). |
| NFR-4 | Licence/credit lines recorded in manifests for CC BY 4.0 mesh files (source for the future parent-panel credits page). |
| NFR-5 | All automated assertions run headlessly and deterministically; the only manual step is the FR-9 playtest verdict. |

## Acceptance Criteria

| ID | Criterion | Verifies |
| --- | --- | --- |
| AC-1 | Manifest files exist for T. rex and Prehistoric Valley with id, path, measured size, tris, rig notes, credit line per asset. | FR-1 |
| AC-2 | Every manifest GLB path resolves to a committed file under `assets/polyfork/`. | FR-2 |
| AC-3 | Headless test loads the placements JSON via the loader and the spawned instance count matches the JSON entry count (full kit). | FR-3 |
| AC-4 | Spawned positions/scales match placement values within tolerance (identity mapping measured, not assumed). | FR-4 |
| AC-5 | Measured T. rex AABB height/length recorded in evidence and manifest; catalogue ~7.7 m confirmed or corrected with reason. | FR-5 |
| AC-6 | Probe evidence lists T. rex bones/clips; decision recorded (clip path or procedural fallback); fallback, if any, animates the proof T. rex headlessly. | FR-6 |
| AC-7 | Manifest-verify exits 0: all ids resolve, sizes match measured values, credit lines present; it exits non-zero on a deliberately corrupted manifest (negative test or recorded manual check). | FR-7 |
| AC-8 | `gd-tools.toml` has `min_percent=80`, `enabled=true`; coverage run reports a non-empty file list and ≥80% for new production GDScript. | FR-8 |
| AC-9 | Phase evidence records the dad+son playtest verdict on the walk look (pass, or issues recorded with follow-up). | FR-9 |

## Edge Cases

- **`POLYFORK_API_KEY` unavailable:** composed kit placements cannot be fetched. Fallback: hand-author minimal placements JSON from individually downloadable GLBs (no key needed), record the deviation, and downgrade AC-3 to the authored subset with reason. The loader proof still stands.
- **T. rex GLB has no rig or no usable walk clip:** procedural fallback per FR-6 (minimal leg-swing/bob proof, not final animation).
- **Measured size differs from catalogue:** manifest carries measured values; manifest-verify compares against the manifest, and the catalogue discrepancy is recorded in evidence.
- **Placement references a missing GLB:** manifest-verify (FR-7) fails first; the loader itself must surface a clear error rather than spawning a null instance silently.
- **Godot import alters GLB scale:** measured post-import AABB is the source of truth for FR-5/AC-5.

## Dependencies

- **Tracks:** `20261212-bootstrap-godot-project` (RM-1) — complete and merged; merge commit is an ancestor of `main`.
- **External:** polyfork.dev CDN (free GLBs, no auth for individual assets); `POLYFORK_API_KEY` environment variable (free account) only if composed kit placements require it — never committed.

## Open Questions & Assumptions

- **Assumption:** three.js y-up metres map identity to Godot y-up (origin/rotation conventions proven by measurement tests; any discovered axis/origin correction is recorded as a deviation with the corrected mapping).
- **Assumption:** Prehistoric Valley placements JSON is obtainable (via key or kit contract data). If not, the Edge Cases fallback applies.
- **Question (answered by probe):** exact kit placement count/schema and T. rex clip inventory — Phase 1 probe evidence answers both before the loader is finalised.

## References

- conductor/product.md — Integrations & dependencies; Risks & unknowns #1.
- conductor/tech-stack.md — Assets: Polyfork pipeline (manifest + placements loader architecture).
- conductor/workflow.md — asset phases run the repo manifest-verify script; verification strategy.
- conductor/archive/20261212-bootstrap-godot-project/review.md — S1 coverage-config debt.
- Polyfork asset `tyrannosaurus-rex-adf79f` (Tyrannosaurus Rex GLB).
