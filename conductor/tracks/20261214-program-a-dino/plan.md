# Program-a-Dino core loop — Implementation Plan

> **Branch:** `feat/20261214-program-a-dino`
> **Base:** `main` @ `de94541a183cbea3135dc9509ce1dc9252315f28`
>
> Phase states are `pending`, `in_progress`, `verified`, `failed`, or `blocked`.
> Only the primary agent writes this file. Phase subagents report results and the
> primary records them.

## Phase 1: Route executor + lesson data

- **Goal:** Deterministic headless logic: lesson grids and step execution produce correct tile outcomes (walk/turn/jump/bonk/egg) for all three handmade lessons.
- **Depends on:** none
- **Covers:** FR-2, FR-5, FR-6, AC-4, AC-5
- **Touches:** `scripts/program_executor.gd`, `scripts/program_lessons.gd`, `tests/test_program_executor.gd`, `tests/test_program_lessons.gd`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && New-Item -ItemType Directory -Force builds | Out-Null && godot --export-release "Windows Desktop" builds/dino-yard-hub.exe && Test-Path builds/dino-yard-hub.exe`
- **Status:** pending

- [x] **P1.T1: Lesson data model** — covers: FR-2
  - [x] **P1.T1.1: Define lesson grid** (start tile + heading, egg tile, log tile in lesson 3, slot counts 3/4/5)
  - [x] **P1.T1.2: Encode the three handmade lessons** with solvability fixtures
- [x] **P1.T2: Route executor** — covers: FR-5, FR-6
  - [x] **P1.T2.1: Step semantics** for WALK / TURN LEFT / TURN RIGHT / JUMP with bump detection
  - [x] **P1.T2.2: Stop-on-egg and bonk stop-reporting** outcomes
- [x] **P1.T3: Executor and lesson tests** — covers: AC-4, AC-5
  - All lessons solvable headless; wrong routes (e.g. all-WALK in lesson 2) bonk at the expected step

## Phase 2: Station scene, card interaction, GO run presentation

- **Goal:** The station is playable in the exported build: planning view with tiles/cards/signs, stick-focus + button-cycle + GO, glowing active card, follow cam during runs, bonk/egg presentation, and the hub PROGRAM door enterable.
- **Depends on:** Phase 1
- **Covers:** FR-1, FR-3, FR-4, FR-7, FR-8, FR-9, AC-1, AC-2, AC-3, AC-6, AC-7, AC-9, AC-10
- **Touches:** `scenes/program_a_dino.tscn`, `scripts/program_station.gd`, `scripts/program_cards.gd`, `scripts/hub_door.gd`, `assets/polyfork/prehistoric-valley/program-placements.json`, `tests/test_program_station.gd`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . -s tools/manifest_verify.gd && New-Item -ItemType Directory -Force builds | Out-Null && godot --export-release "Windows Desktop" builds/dino-yard-hub.exe && Test-Path builds/dino-yard-hub.exe`
- **Status:** pending

- [x] **P2.T1: Station scene dressing** — covers: FR-2
  - [x] **P2.T1.1: `program_a_dino.tscn` planning view** — tiles, start pad, egg/log props via manifested placements
  - [x] **P2.T1.2: Signs** — lesson signs 1/2/3, RETURN sign, card slot displays with word + icon
- [x] **P2.T2: Card interaction** — covers: FR-3, FR-4, FR-9
  - [x] **P2.T2.1: Focus movement + card cycling** (wrap, steady highlight, input ignored during run, keyboard equivalents)
  - [x] **P2.T2.2: GO slot gating + lesson switching/reset**
- [x] **P2.T3: GO run presentation** — covers: FR-5, FR-6, FR-7
  - [x] **P2.T3.1: Sequential playback** — active-card glow, T. rex walk/turn/jump animation, follow camera during run only
  - [x] **P2.T3.2: Bonk + egg celebration + unlock state** (in-session)
- [x] **P2.T4: Hub door wiring + station tests** — covers: FR-1, AC-1, AC-3, AC-6, AC-9
  - [x] **P2.T4.1: PROGRAM door enterable** from the hub; RETURN exits to hub
  - [x] **P2.T4.2: Station interaction tests** (focus/cycle/GO gating, lesson switching, keyboard equivalents)
- [x] **P2.T5: Evidence captures** — covers: AC-2, AC-7
  - Planning / run / bonk / egg screenshots recorded in `verification/`

## Phase 3: Dad+son playtest hard gate

- **Goal:** Human verdict on the exported build recorded as evidence (AC-8); the phase does not close on agent evidence alone.
- **Depends on:** Phase 2
- **Covers:** AC-8, FR-4, FR-5
- **Touches:** `conductor/tracks/20261214-program-a-dino/verification/phase-3.md`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && New-Item -ItemType Directory -Force builds | Out-Null && godot --export-release "Windows Desktop" builds/dino-yard-hub.exe && Test-Path builds/dino-yard-hub.exe`
- **Status:** pending

- [x] **P3.T1: Dad+son playtest verdict** — covers: AC-8
  - [x] **P3.T1.1: Record verdicts + child's verbatim paraphrase** in `verification/phase-3.md`
  - If the verdict is needs-work, legibility/feel fixes land inside Phase 3 (max 2 rounds), then the gate re-stops for re-playtest; AC-8 stays pending-human-gate until a pass verdict is recorded.

## Phase R1: Review Fixes

- **Goal:** Resolve review findings F1, F2, F3, F4 from the track review (verdict BLOCK).
- **Depends on:** Phase 3
- **Covers:** F1, F2, F3, F4
- **Touches:** `scripts/program_station.gd`, `scripts/program_cards.gd`, `tests/test_program_station.gd`, `tests/test_program_cards.gd`, `conductor/tracks/20261214-program-a-dino/verification/phase-R1.md`, `conductor/tracks/20261214-program-a-dino/verification/run-mid-walk.png`, `conductor/tracks/20261214-program-a-dino/verification/run-jump-log.png`, `conductor/tracks/20261214-program-a-dino/verification/run-bonk.png`, `conductor/tracks/20261214-program-a-dino/verification/egg-celebration.png`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . -s tools/manifest_verify.gd`
- **Status:** pending

- [ ] **R1.T1: Resolve F1** — prime held-action state at build so a button/stick held through the door press is not a phantom first-frame edge in the station
- [ ] **R1.T2: Resolve F2** — lesson unlocks persist for the app session across station re-entry (static/session storage adopted by each new station; test reset hook)
- [ ] **R1.T3: Resolve F3** — `ProgramStation.set_card` refreshes board visuals on success; recapture run-state PNGs posed through it
- [ ] **R1.T4: Resolve F4** — degraded-build test runs a full lesson to celebration/unlock with null props (and log jump with null log prop)
