# Spike: Nano Banana spectrogram SFX via Antigravity — Implementation Plan

> **Branch:** `chore/20261214-nano-banana-sfx-spike`
> **Base:** `main` @ `6e3c4b8daa2ea7046103861c0d924254ede119b7`
>
> Phase states are `pending`, `in_progress`, `verified`, `failed`, or `blocked`.
> Only the primary agent writes this file. Phase subagents report results and the
> primary records them.

## Phase 1: Generate, convert, normalize

- **Goal:** 4 spectrogram PNGs generated via Antigravity/Nano Banana, converted
  to loudnormed WAVs, generation log written
- **Depends on:** none
- **Covers:** FR-1, FR-2, FR-3, FR-4, AC-1, AC-2, AC-3, AC-4
- **Touches:** `assets/audio/sfx/spike-nanobanana/`, `tools/spectrogram_to_audio.py`
  (or equivalent local converter), `docs/audio-generation-log.md`
- **Verification:** `gd-tools lint && gd-tools format --check && gd-tools test --coverage --min 80 && godot --headless --path . --import && New-Item -ItemType Directory -Force builds && gd-tools export-release "Windows Desktop" builds/dino-yard-hub.exe && Test-Path builds/dino-yard-hub.exe` plus ffprobe duration check per WAV
- **Status:** verified
- **Result:** verified
- **Checkpoint:** 2aceba5
- **Evidence:** conductor/tracks/20261214-nano-banana-sfx-spike/verification/phase-1.md

- [x] **P1.T1: Generate 4 spectrogram images via Antigravity** — covers: FR-1
  - [x] Egg-hatch crackle (short bright speckles/arcs, 1–3 s)
  - [x] Silly bonk (single low thump arc, 0.3–1 s)
  - [x] Happy arpeggio ding (rising steps, 1–3 s)
  - [x] Dawn birdsong (scattered chirps high band, 4–8 s)
- [x] **P1.T2: Convert PNGs to WAVs, loudnorm, write generation log** — covers:
  FR-2, FR-3, FR-4

## Phase 2: Dad ear gate

- **Goal:** Dad hears all 4 WAVs and records keep/drop + note per sound
- **Depends on:** Phase 1
- **Covers:** FR-5, AC-5
- **Touches:** `conductor/tracks/20261214-nano-banana-sfx-spike/verification/phase-2.md`
- **Verification:** verdict sheet complete (4 verdicts + notes); workflow verify
  chain re-run green
- **Status:** blocked
- **Result:** pending-human-gate (hard human gate AC-5; awaiting dad ear verdicts for all 4 WAVs)
- **Evidence:** conductor/tracks/20261214-nano-banana-sfx-spike/verification/phase-2.md

- [ ] **P2.T1: Dad ear verdict per sound (hard human gate)** — covers: FR-5
  - [x] Stop and report blocked/action-needed to the tower with the verdict
    sheet pending-human-gate; never invent a verdict
  - [ ] On dad's verdicts: record keep/drop + notes, note wiring candidates
    for RM-9/follow-up
