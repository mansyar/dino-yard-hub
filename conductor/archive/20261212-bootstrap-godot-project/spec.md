# Bootstrap Godot project: gd-tools init, Windows export preset, chunky font, verify chain green — Specification

> Requirements are stable. Once an `FR`, `NFR`, or `AC` ID is approved, do not
> renumber it. If a requirement is removed, mark it `Withdrawn` instead of
> deleting it.

## Overview

Create the Godot 4.7.2.stable.mono project skeleton at the repo root: initialize
gd-tools 0.10.0, configure a placeholder main scene with borderless-fullscreen
display, embed the Fredoka (OFL) font as the default font, add the
`Windows Desktop` export preset, and prove the whole workflow verification
chain runs green. Roadmap item RM-1; the foundation every later v1 track
(RM-2 onward) builds on.

## Problem / Motivation

Today the repo contains Conductor documentation only — no `project.godot`, no
scenes, no code. Every configured workflow command (`godot --import`,
`gd-tools lint/test`, Windows export) therefore fails or reports partial, and
RM-2 (the Polyfork asset-pipeline spike, risk #1 in product.md) has no project
to import GLBs into. `conductor/workflow.md` explicitly assigns creation of
the export preset and `builds/` path to the first track, and
`conductor/tech-stack.md` assigns `gd-tools init` to the first track. Without
this track, no later track can start from a verified base.

## Goals & Success Metrics

- **Goal:** An empty-but-launchable Godot project whose full verification
  chain passes, so subsequent tracks inherit a green baseline.
- **Metric:** The configured `verify_phase` chain (lint, format check, tests
  with 80% new-code coverage gate, headless import, headless Windows export)
  exits 0, with evidence recorded in `verification/phase-1.md`.

## Scope

### In Scope

- Run `gd-tools init` at the repo root (deploys its test/editor/coverage
  addons and configs) without disturbing `conductor/` or `.opencode/`.
- `project.godot` settings: placeholder main scene, borderless fullscreen
  display default; renderer and other engine defaults unchanged.
- Minimal placeholder main scene (`scenes/main.tscn`): a `Node3D` root with a
  `Label3D` placeholder word — no gameplay, input handling, or game logic.
- Fredoka SemiBold/Bold font files committed under `assets/fonts/` with the
  OFL licence text (`OFL.txt`); Fredoka set as the project default font.
- Export preset named `Windows Desktop` producing
  `builds/dino-yard-hub.exe` (gitignored output).
- One `GdToolsTest` smoke suite asserting the main scene loads headlessly.
- Phase evidence at
  `conductor/tracks/20261212-bootstrap-godot-project/verification/phase-1.md`.

### Out of Scope

- Any gameplay: hub yard, T. rex controller, station doors, GLB assets
  (RM-2/RM-3), input actions beyond engine defaults.
- Audio of any kind (RM-9).
- Final application icon/branding (Godot default placeholder icon retained).
- CI workflow (none exists; local verification only per workflow.md).
- Godot or gd-tools version upgrades (pinned; upgrades are their own tracks).

## Functional Requirements

| ID | Requirement | Priority |
| --- | --- | --- |
| FR-1 | A Godot project exists at the repo root and `godot --headless --path . --import` exits 0 on the pinned 4.7.2.stable.mono build. | must |
| FR-2 | `gd-tools init` has been run: its test/editor/coverage addons and configs are present, and `gd-tools lint` and `gd-tools format --check` execute. | must |
| FR-3 | The placeholder main scene is configured as the project's main scene and the display defaults to borderless fullscreen. | must |
| FR-4 | Fredoka (OFL) font files are committed with the licence text, and Fredoka is set as the project default font for child-facing text. | must |
| FR-5 | An export preset named `Windows Desktop` exists and headless export produces `builds/dino-yard-hub.exe`. | must |
| FR-6 | A `GdToolsTest` smoke suite proves the main scene loads (instantiates) headlessly. | must |
| FR-7 | The full configured `verify_phase` chain passes and its results are recorded as phase evidence. | must |

## Non-Functional Requirements

| ID | Requirement |
| --- | --- |
| NFR-1 | Pinned tool versions only (Godot 4.7.2.stable.mono, gd-tools 0.10.0); no mid-track upgrades. |
| NFR-2 | No secrets or credentials introduced; `builds/` remains gitignored. |
| NFR-3 | The Fredoka OFL licence text is committed alongside the font files (licence traceability for a shipped game). |
| NFR-4 | The placeholder scene carries no gameplay or input logic, so it cannot be mistaken for the RM-3 hub. |

## Acceptance Criteria

| ID | Criterion | Verifies |
| --- | --- | --- |
| AC-1 | `godot --headless --path . --import` exits 0. | FR-1 |
| AC-2 | gd-tools init artifacts are present in the repo; `gd-tools lint` and `gd-tools format --check` exit 0. | FR-2 |
| AC-3 | `project.godot` names the placeholder scene as main scene and sets borderless fullscreen; the scene instantiates under the smoke test. | FR-3 |
| AC-4 | Fredoka font file(s) and `OFL.txt` exist under `assets/fonts/`; the project default-font setting references Fredoka. | FR-4 |
| AC-5 | `godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe` exits 0 and the exe file exists. | FR-5 |
| AC-6 | `gd-tools test` passes, including the smoke suite that loads the main scene. | FR-6 |
| AC-7 | The full `verify_phase` chain exits 0 and `verification/phase-1.md` records each layer's result. | FR-7 |

## Edge Cases

- `gd-tools init` on a non-empty root: confirm it leaves `conductor/` and
  `.opencode/` untouched; if init writes its own `project.godot`, adjust the
  display/main-scene settings afterwards and record any deviation.
- Missing tooling (Godot binary, export templates, gd-tools CLI): follow the
  workflow fallback ladder — report the exact missing piece (all verified
  present on this machine at track creation: Godot 4.7.2.stable.mono,
  gd-tools 0.10.0, ffmpeg 8.1.1, 4.7.2.stable.mono export templates).
- Near-zero new code vs the 80% coverage gate: the smoke suite is the covered
  code; if the coverage tool reports no-data, mark the phase partial with that
  reason rather than claiming verified.
- Fredoka download unreachable during implementation: report blocked with the
  evidence; do not substitute another font without approval.

## Dependencies

- **Tracks:** none (RM-1 is the first track; RM-2 depends on this one).
- **External:** Local installs only (Godot, gd-tools, export templates);
  Fredoka OFL font files downloaded at implementation time (no credentials).

## Open Questions & Assumptions

- **Assumption:** Godot renderer defaults are retained (Forward+); RM-2/RM-3
  may revisit if the asset spike shows a need.
- **Assumption:** Placeholder scene lives at `scenes/main.tscn`; if
  `gd-tools init` dictates a different layout, the deviation is recorded in
  the phase evidence.
- **Assumption:** The application icon stays the Godot default placeholder;
  final icon/branding is a later track.
- **Assumption:** Verification is local only; adding CI is a separate chore.
- Interview decisions (2026-12-12): font = Fredoka; display = borderless
  fullscreen; placeholder boot scene included; smoke test included;
  fast-track combined spec+plan approval used.

## References

- `conductor/product.md` (v1 scope, risk order)
- `conductor/tech-stack.md` (gd-tools init in first track; pinned versions)
- `conductor/product-guidelines.md` (borderless fullscreen; chunky font in first track)
- `conductor/workflow.md` (commands, verify chain, fallback ladder)
- `conductor/roadmap.md` RM-1
