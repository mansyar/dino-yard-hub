# Phase 2 Verification — Dad Ear Gate (Pending Human Gate)

- **Track:** 20261214-nano-banana-sfx-spike
- **Phase:** 2 (P2.T1 — Dad ear verdict per sound)
- **Date:** 2026-12-14
- **Branch:** t3/nano-banana-sfx-spike
- **Phase 1 Checkpoint:** 2aceba5 (state commit: 19d5aa3)
- **Result:** pending-human-gate (blocked on dad ear gate, AC-5; no verdict invented)

## Candidate Sounds to Listen To

All 4 WAVs live under `assets/audio/sfx/spike-nanobanana/` (worktree path: `C:\Users\Ansyar\.t3\worktrees\dino-yard-hub\t3-f33f3c22-71e3-47ed-ab1f-eb057d85059d\assets\audio\sfx\spike-nanobanana\`):

| # | Sound | WAV Path | Spectrogram PNG | Duration | Output Loudness | True Peak |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `egg-hatch-crackle` | `assets/audio/sfx/spike-nanobanana/egg-hatch-crackle.wav` | `assets/audio/sfx/spike-nanobanana/egg-hatch-crackle.png` | 2.000 s | −17.17 LUFS | −1.00 dBTP |
| 2 | `silly-bonk` | `assets/audio/sfx/spike-nanobanana/silly-bonk.wav` | `assets/audio/sfx/spike-nanobanana/silly-bonk.png` | 0.600 s | −15.99 LUFS | −5.11 dBTP |
| 3 | `happy-arpeggio-ding` | `assets/audio/sfx/spike-nanobanana/happy-arpeggio-ding.wav` | `assets/audio/sfx/spike-nanobanana/happy-arpeggio-ding.png` | 2.200 s | −15.98 LUFS | −8.89 dBTP |
| 4 | `dawn-birdsong` | `assets/audio/sfx/spike-nanobanana/dawn-birdsong.wav` | `assets/audio/sfx/spike-nanobanana/dawn-birdsong.png` | 5.500 s | −15.93 LUFS | −1.00 dBTP |

## Verdict Sheet (Pending Dad's Ear)

> Instructions: Play each WAV at comfortable/max desk volume and record `keep` or `drop`, a one-line note, and any RM-9 / follow-up wiring candidate notes. A "drop all" verdict with notes still counts as spike success.

| Sound | Verdict (`keep` / `drop`) | Dad's Note | RM-9 / Wiring Candidate |
| --- | --- | --- | --- |
| `egg-hatch-crackle` | _pending-human-gate_ | _pending_ | _pending_ |
| `silly-bonk` | _pending-human-gate_ | _pending_ | _pending_ |
| `happy-arpeggio-ding` | _pending-human-gate_ | _pending_ | _pending_ |
| `dawn-birdsong` | _pending-human-gate_ | _pending_ | _pending_ |

## Acceptance Criteria

| ID | Criterion | Status | Evidence |
| --- | --- | --- | --- |
| AC-5 | Verdict sheet records dad keep/drop + note for each of the 4 sounds (hard human gate) | pending-human-gate | Blocked here until dad listens and returns verdicts for all 4 WAVs |
