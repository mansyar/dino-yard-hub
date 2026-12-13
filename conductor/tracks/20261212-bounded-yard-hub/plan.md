# Bounded yard hub: stick + one-button T. rex, station doors/word signs, locked future doors — Implementation Plan

> **Branch:** `t3/bounded-yard-hub`
> **Base:** `main` @ `7e8dacb814e22c5e4d3f88ab7d455d38d8133502`
>
> Phase states are `pending`, `in_progress`, `verified`, `failed`, or `blocked`.
> Only the primary agent writes this file. Phase subagents report results and the
> primary records them.

## Phase 1: Hub foundation — input, scene, bounds, movement

- **Goal:** Hub scene boots as the main scene under a fixed wide camera; input
  actions (stick/button + keyboard equivalents) drive the coloured T. rex
  camera-relatively inside a fenced, clamped yard with Walk/Idle states.
- **Depends on:** none
- **Covers:** FR-1, FR-2, FR-3, FR-4, AC-1, AC-2, AC-3, AC-4
- **Touches:** `project.godot`, `scenes/hub.tscn`, `scripts/hub.gd`, `scripts/hub_trex.gd`, `tests/**`, `conductor/tracks/20261212-bounded-yard-hub/**`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && New-Item -ItemType Directory -Force builds | Out-Null && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe && godot --headless --path . -s tools/manifest_verify.gd; if (-not (Test-Path builds/dino-yard-hub.exe)) { exit 1 }`
- **Status:** verified
- **Result:** verified
- **Checkpoint:** b72f2a1
- **Evidence:** conductor/tracks/20261212-bounded-yard-hub/verification/phase-1.md

- [x] **P1.T1: Input actions** — covers: FR-1
  - [x] **P1.T1.1: Define move + interact actions in `project.godot` — left stick and gamepad button primary, WASD/arrows + Space/Enter on the same actions, stick deadzone 0.2**
  - [x] **P1.T1.2: Headless test reads the actions back from InputMap (AC-1)**
- [x] **P1.T2: Hub scene, camera, bounds, main-scene switch** — covers: FR-2, FR-3
  - [x] **P1.T2.1: Build `scenes/hub.tscn` with fixed wide angled camera framing the whole yard; spawn T. rex with vertex-colour materials + Valley placements subset scenery (reuse RM-2 loader approach)**
  - [x] **P1.T2.2: Fence boundary visuals + yard rectangle; failures to leave the yard clamp on all sides/diagonals/corners**
  - [x] **P1.T2.3: Set hub as main scene in `project.godot`; proof yard scene/script/tests untouched**
- [x] **P1.T3: T. rex player controller** — covers: FR-3, FR-4
  - [x] **P1.T3.1: Camera-relative movement from the move action, smooth turning toward heading, constant comfortable speed, bounds clamp applied every frame**
  - [x] **P1.T3.2: Animation states — Walk while moving, Idle while stopped (missing clip is a no-op, RM-2 precedent)**
  - [x] **P1.T3.3: Headless tests: heading mapping, turn convergence, clamp, Walk/Idle state (AC-2, AC-3, AC-4)**

## Phase 2: Doors, signs, and locked-door interaction

- **Goal:** Five station doors with one-word Fredoka signs stand at the yard
  edge; the nearest door highlights steadily and the one button wiggles it —
  every door stays locked in this track; no fail/pressure states exist.
- **Depends on:** Phase 1
- **Covers:** FR-5, FR-6, FR-7, AC-5, AC-6, AC-7
- **Touches:** `scenes/hub.tscn`, `scripts/hub.gd`, `scripts/hub_door.gd`, `project.godot`, `tests/**`, `conductor/tracks/20261212-bounded-yard-hub/**`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && New-Item -ItemType Directory -Force builds | Out-Null && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe && godot --headless --path . -s tools/manifest_verify.gd; if (-not (Test-Path builds/dino-yard-hub.exe)) { exit 1 }`
- **Status:** verified
- **Result:** verified
- **Checkpoint:** 58e9966
- **Evidence:** conductor/tracks/20261212-bounded-yard-hub/verification/phase-2.md

- [x] **P2.T1: Five doors and word signs** — covers: FR-5
  - [x] **P2.T1.1: Doorway props along the far yard edge, each locked/dimmed, with a chunky Fredoka Label3D sign: PROGRAM, TRUCKS, SPACE, FARM, DRIVE**
  - [x] **P2.T1.2: Headless hub-build test finds all five doors and sign texts (AC-5)**
- [x] **P2.T2: Proximity highlight and wiggle interaction** — covers: FR-6, FR-7
  - [x] **P2.T2.1: Nearest door in range gets a steady highlight (no strobe); interact press plays a soft wiggle; door remains locked — including PROGRAM (opens in RM-4)**
  - [x] **P2.T2.2: Headless tests: nearest-door selection, wiggle state, doors never open (AC-6); assert no timer/score/fail/quit logic and no banned words on signs (AC-7)**

## Phase 3: Dad+son gamepad playtest gate

- **Goal:** The exported build is playtested by dad+son at desk distance with a
  real gamepad; the verdict on stick/button feel is recorded with screenshot
  evidence (workflow human-only exception — hard gate).
- **Depends on:** Phase 2
- **Covers:** FR-8, AC-8
- **Touches:** `conductor/tracks/20261212-bounded-yard-hub/**` (+ a blocking-feel fix inside Phase 1–2 touches only if the verdict requires it, recorded as a deviation)
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && New-Item -ItemType Directory -Force builds | Out-Null && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe && godot --headless --path . -s tools/manifest_verify.gd; if (-not (Test-Path builds/dino-yard-hub.exe)) { exit 1 }` — plus human gate: dad+son playtest verdict recorded in evidence (workflow manual exception). The implementation thread must stop at this gate and report blocked/action-needed until the verdict exists.
- **Status:** verified
- **Result:** verified — AC-8 complete: check #4 pass (dad "looks good", 2026-12-13), checks #1 #2 #3 #5 #6 pass (dad "eeverything feel good"), check #7 pass (child verbatim: "Move the stick"). Fix rounds 1–2 and the asset-sourcing fix are recorded in the evidence.
- **Checkpoint:** 6bd004c
- **Evidence:** conductor/tracks/20261212-bounded-yard-hub/verification/phase-3.md

- [x] **P3.T1: Record the playtest verdict** — covers: FR-8
  - [x] **P3.T1.1: Dad+son playtest on the exported build (real gamepad, desk distance): stick/button feel verdict recorded with screenshot/clip evidence in `verification/phase-3.md` (AC-8)**
