# Retire asset risk: Polyfork manifest/placements loader, coordinate conversion, T. rex scale + walk-cycle decision — Implementation Plan

> **Branch:** `feat/20261212-retire-asset-risk`
> **Base:** `main` @ `7f86e7dd120a9b6e390eb61fe1159405635428ea`
>
> Phase states are `pending`, `in_progress`, `verified`, `failed`, or `blocked`.
> Only the primary agent writes this file. Phase subagents report results and the
> primary records them.

## Phase 1: Probe assets, author manifests, manifest-verify gate

- **Goal:** T. rex + Prehistoric Valley GLBs on disk and measured; manifests
  authored from measurements; T. rex rig/clip probe recorded with the
  walk-cycle decision; manifest-verify hard gate passes.
- **Depends on:** none
- **Covers:** FR-1, FR-2, FR-5, FR-6 (probe + decision), FR-7, AC-1, AC-2, AC-5, AC-6 (probe), AC-7
- **Touches:** `assets/polyfork/**`, `tools/**`, `tests/**`, `conductor/tracks/20261212-retire-asset-risk/**`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe && godot --headless --path . -s tools/manifest_verify.gd`
- **Status:** verified

- [x] **P1.T1: Fetch Polyfork assets** — covers: FR-2
  - [x] **P1.T1.1: Download T. rex GLB and Prehistoric Valley GLBs to `assets/polyfork/`**
  - [x] **P1.T1.2: Obtain composed placements JSON (`POLYFORK_API_KEY` env only if needed; record fallback if unavailable)** — fallback applied: hand-authored placements (no key; kit has no composed layout)
- [x] **P1.T2: Probe GLBs headlessly** — covers: FR-5, FR-6
  - [x] **P1.T2.1: Measure per-asset AABB size and tris against catalogue values**
  - [x] **P1.T2.2: Probe T. rex rig bones and animation clips; record walk-cycle decision evidence** — decision: wire usable `Walk` clip (1.9 s, 23 bones) in Phase 3
- [x] **P1.T3: Author manifests and manifest-verify gate** — covers: FR-1, FR-7
  - [x] **P1.T3.1: Write per-kit manifest JSONs from measured values (credit lines included)**
  - [x] **P1.T3.2: Implement `tools/manifest_verify.gd`; hard gate passes (ids resolve, sizes match, credits present)**

## Phase 2: Placements loader, proof scene, coverage fold-in

- **Goal:** GDScript loader spawns the full kit placements + T. rex into a
  proof scene under identity coordinate mapping; tests assert counts,
  positions, and scale; coverage config committed at the real 80% gate.
- **Depends on:** Phase 1
- **Covers:** FR-3, FR-4, FR-8, AC-3, AC-4, AC-8
- **Touches:** `scripts/**`, `scenes/**`, `tests/**`, `gd-tools.toml`, `conductor/tracks/20261212-retire-asset-risk/**`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe && godot --headless --path . -s tools/manifest_verify.gd`
- **Status:** verified

- [x] **P2.T1:** Placements loader (GDScript)** — covers: FR-3, FR-4
  - [x] **P2.T1.1:** Load placements JSON; spawn GLB instances identity-mapped (three.js y-up → Godot y-up)**
  - [x] **P2.T1.2:** Clear error on missing GLB reference (no silent null spawns)**
- [x] **P2.T2:** Proof scene assembly** — covers: FR-3
  - [x] **P2.T2.1:** Proof scene spawns full Prehistoric Valley placements plus T. rex at measured scale**
- [x] **P2.T3:** Coverage fold-in and loader tests** — covers: FR-8
  - [x] **P2.T3.1:** Set `gd-tools.toml` `min_percent=80`, `enabled=true`**
  - [x] **P2.T3.2:** Integration tests: spawn count, position/scale tolerance, error cases; real coverage ≥80% on new code**

## Phase 3: Walk-cycle decision implementation and playtest gate

- **Goal:** Walk-cycle decision implemented (clip wiring or minimal procedural
  fallback); dad+son playtest verdict on the walk look recorded as evidence.
- **Depends on:** Phase 2
- **Covers:** FR-6, FR-9, AC-6, AC-9
- **Touches:** `scripts/**`, `scenes/**`, `tests/**`, `conductor/tracks/20261212-retire-asset-risk/**`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe && godot --headless --path . -s tools/manifest_verify.gd` — plus human gate: dad+son playtest verdict recorded in evidence (workflow manual exception).
- **Status:** blocked — P3.T1 implementation verified; P3.T2 dad+son playtest verdict is a human gate (reported to control tower, awaiting verdict)

- [x] **P3.T1:** Implement walk-cycle decision** — covers: FR-6
  - [x] **P3.T1.1:** Wire AnimationPlayer clip playback, or minimal procedural leg-swing/bob fallback if probe found no usable clip**
- [ ] **P3.T2: Record playtest verdict** — covers: FR-9
  - [ ] **P3.T2.1: Dad+son playtest verdict on the walk look recorded with screenshot/clip evidence (human gate)**
