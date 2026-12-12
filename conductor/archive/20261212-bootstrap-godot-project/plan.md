# Bootstrap Godot project: gd-tools init, Windows export preset, chunky font, verify chain green — Implementation Plan

> **Branch:** `chore/20261212-bootstrap-godot-project`
> **Base:** `main` @ `fab3d00429919c7bc19a46f3073515f405f95781`
>
> Phase states are `pending`, `in_progress`, `verified`, `failed`, or `blocked`.
> Only the primary agent writes this file. Phase subagents report results and the
> primary records them.

## Phase 1: Bootstrap & green verify chain

- **Goal:** An empty-but-launchable Godot project at the repo root that passes
  the full configured verification chain (lint, format, tests + 80% coverage
  gate, headless import, headless Windows export).
- **Depends on:** none
- **Covers:** FR-1, FR-2, FR-3, FR-4, FR-5, FR-6, FR-7, AC-1, AC-2, AC-3, AC-4, AC-5, AC-6, AC-7
- **Touches:** `project.godot`, `export_presets.cfg`, `icon.svg`, `scenes/**`,
  `assets/fonts/**`, `tests/**`, `addons/**` (deployed by `gd-tools init`)
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe`
- **Status:** verified-with-override (coverage-override-accepted; AC-7 partial — evidence result partial)

- [x] **P1.T1: Initialize project & gd-tools** — covers: FR-1, FR-2
  - [x] **P1.T1.1: Run `gd-tools init` at the repo root** — confirm its
    test/editor/coverage addons and configs land without modifying
    `conductor/` or `.opencode/`.
  - [x] **P1.T1.2: Set project boot settings** — main scene path and
    borderless-fullscreen display in `project.godot`; renderer defaults
    unchanged.
- [x] **P1.T2: Placeholder scene, font & export preset** — covers: FR-3, FR-4, FR-5
  - [x] **P1.T2.1: Create placeholder main scene** — minimal `Node3D` +
    `Label3D` under `scenes/`; no input handling or game logic.
  - [x] **P1.T2.2: Add Fredoka font** — SemiBold/Bold files plus `OFL.txt`
    under `assets/fonts/`; set Fredoka as the project default font.
  - [x] **P1.T2.3: Create Windows export preset** — preset named
    `Windows Desktop` targeting `builds/dino-yard-hub.exe`.
- [x] **P1.T3: Smoke test & verify chain** — covers: FR-6, FR-7
  - [x] **P1.T3.1: Add boot smoke suite** — a `GdToolsTest` suite asserting
    the main scene loads/instantiates headlessly.
  - [x] **P1.T3.2: Run verify chain & record evidence** — execute the phase
    Verification command exactly as written; write
    `conductor/tracks/20261212-bootstrap-godot-project/verification/phase-1.md`.

**Result:** verified-with-override (coverage-override-accepted; evidence result partial; AC-7 partial — see below)
**Checkpoint:** 8f5cb7a
**Evidence:** conductor/tracks/20261212-bootstrap-godot-project/verification/phase-1.md

Coverage override: `gd-tools test --coverage --min 80` reports no-data (0.0%, `"files": []`)
because this phase adds no production GDScript to measure and NFR-4 forbids a placeholder
script; recorded as partial in phase-1.md (Primary verification section) rather than claimed
verified. All other chain layers pass (AC-1..AC-6 pass; AC-7 partial on coverage only).
