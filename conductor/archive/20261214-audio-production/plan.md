# Audio production: full Kokoro voice core lines, jsfxr SFX spike, ACE-Step music spike, ffmpeg loudnorm + generation log — Implementation Plan

> **Branch:** `t3/audio-production-phase3-gate`
> **Base:** `main` @ `89ef73b9ed6f8017173ec7d61b068b12503b634a`
>
> Phase states are `pending`, `in_progress`, `verified`, `failed`, or `blocked`.
> Only the primary agent writes this file. Phase subagents report results and the
> primary records them.

## Phase 1: Voice and SFX production pipeline

- **Goal:** Kokoro core lines and the jsfxr/fallback SFX set exist as committed, loudnormed assets with a complete generation log.
- **Depends on:** none
- **Covers:** FR-1, FR-2, FR-4, FR-5; AC-1, AC-2, AC-4
- **Touches:** `audio/voice/**`, `audio/sfx/**`, `audio/generation-log.md`, `tools/audio_*`, `conductor/tracks/20261214-audio-production/verification/**`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import` plus loudnorm measurements recorded in `verification/phase-1.md`
- **Status:** verified

- [x] **P1.T1: Kokoro core line set** — covers: FR-1
  - [x] **P1.T1.1: Probe Kokoro availability; generate the ~10–15 line core set (station prompts, GO, bonk, egg, door names)**
  - [x] **P1.T1.2: Record per-line log entries (text, voice/params, tool version)**
- [x] **P1.T2: jsfxr SFX spike set** — covers: FR-2
  - [x] **P1.T2.1: Generate bonk, hop, egg, chime, wiggle, tick via jsfxr; record accept or ffmpeg-synth fallback per sound**
- [x] **P1.T3: Loudnorm pass and measurements** — covers: FR-4, FR-5
  - [x] **P1.T3.1: ffmpeg-loudnorm every Phase 1 asset to gentle targets with capped true peaks; record measurements in the generation log**

**Result:** verified
**Checkpoint:** 206250d
**Evidence:** conductor/tracks/20261214-audio-production/verification/phase-1.md

## Phase 2: Music, buses, and event wiring

- **Goal:** Music loop shipped, buses with gentle defaults configured, hub/station events audible in the exported build.
- **Depends on:** Phase 1
- **Covers:** FR-3, FR-6; AC-3, AC-5, AC-7
- **Touches:** `audio/music/**`, `audio/generation-log.md`, `scripts/audio_buses.gd`, `scripts/hub.gd`, `scripts/program_station.gd`, `project.godot`, `tests/test_audio*.gd`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && godot --headless --path . --export-release "Windows Desktop" builds/dino-yard-hub.exe`
- **Status:** verified

- [x] **P2.T1: ACE-Step music spike** — covers: FR-3
  - [x] **P2.T1.1: Generate one gentle hub loop (station variant if feasible); loudnorm and log; procedural-pad fallback if unavailable/rejected**
- [x] **P2.T2: Bus layout and gentle defaults** — covers: FR-6
  - [x] **P2.T2.1: Master/Music/SFX/Voice buses with fixed gentle defaults; headless bus-configuration tests**
- [x] **P2.T3: Event wiring and export proof** — covers: FR-6
  - [x] **P2.T3.1: Wire door wiggle, card cycle, GO, bonk, egg celebration (+ baby hop only if RM-6 is on the base); exported-build smoke evidence that audio ships and plays**

**Result:** verified
**Checkpoint:** e2616a5
**Evidence:** conductor/tracks/20261214-audio-production/verification/phase-2.md

## Phase 3: Dad ear-pick hard gate

- **Goal:** AC-6 recorded from a real listen-and-pick session on the exported build; the track stops at this human gate until verdicts are recorded.
- **Depends on:** Phase 2
- **Covers:** AC-6
- **Touches:** `conductor/tracks/20261214-audio-production/verification/**`, `audio/**` (regenerations/fallbacks only)
- **Verification:** Human gate — verdict sheet in `verification/phase-3.md` completed by dad listening (no agent-command verification)
- **Status:** verified

- [x] **P3.T1: Dad ear-pick session** — covers: AC-6
  - [x] **P3.T1.1: Voice quality, music mood, loudness comfort verdicts recorded; rejects regenerated or fallen back within the fix allowance**

**Result:** verified
**Checkpoint:** a952382
**Evidence:** conductor/tracks/20261214-audio-production/verification/phase-3.md

<!--
The primary appends after acceptance:
**Result:** verified
**Checkpoint:** <short-sha>
**Evidence:** conductor/tracks/<track-id>/verification/phase-1.md
-->

## Phase R1: Review Fixes

- **Goal:** Resolve review findings F1, F2, F3, F4 from `review.md` round 1 (verdict PASS WITH FINDINGS; strict mode requires all fixed before PR).
- **Depends on:** Phase 3
- **Covers:** F1 (FR-6), F2 (FR-4), F3 (FR-6), F4 (FR-5)
- **Touches:** `scripts/program_station.gd`, `scripts/audio_buses.gd`, `tests/test_audio_wiring.gd`, `tests/test_audio_buses.gd`, `tools/audio_loudnorm.py`, `tools/audio_make_music.py`, `tools/audio_make_sfx.py`, `audio/generation-log.md`, `conductor/tracks/20261214-audio-production/verification/**`
- **Verification:** `verify_phase` chain exit 0 (lint, format, coverage ≥80, import, Windows export + exe assertion) plus crafted-WAV loudnorm cap runs for F2, recorded in `verification/phase-R1.md`
- **Status:** verified

- [x] **R1.T1: Resolve F1 — sequence step-0 bonk after GO announcement, with synthetic first-step-bonk test** — covers: F1
- [x] **R1.T2: Resolve F2 — loudnorm tool hard-enforces true-peak cap (true-peak loop + non-zero exit), verified on crafted WAVs** — covers: F2
- [x] **R1.T3: Resolve F3 — `ensure_player` applies bus on reuse, with test** — covers: F3
- [x] **R1.T4: Resolve F4 — commit `tools/audio_make_music.py`; document jsfxr install/`JSFXR_DIR` in tool docstring + generation log** — covers: F4

**Result:** verified
**Checkpoint:** a885e65
**Evidence:** conductor/tracks/20261214-audio-production/verification/phase-R1.md
